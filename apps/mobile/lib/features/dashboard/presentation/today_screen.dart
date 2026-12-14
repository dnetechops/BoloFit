import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/auth/session_controller.dart';
import '../../../core/config/env.dart';
import '../domain/day_summary.dart';
import 'api_health_controller.dart';
import 'today_controller.dart';

/// Today tab: what was logged today. Milestone 6 adds steps/sleep sync and goals.
class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final env = ref.watch(envProvider);
    final user = ref.watch(currentUserProvider);
    final day = ref.watch(todayProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(env.appName)),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(apiHealthProvider);
          ref.invalidate(todayProvider);
          try {
            await ref.read(todayProvider.future);
          } on Object {
            // Shown by the error card.
          }
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Hi ${user?.name ?? ''} 👋',
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),
            day.when(
              data: (d) => _DayView(d),
              loading: () => const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Card(
                child: ListTile(
                  key: const Key('today-error'),
                  leading: Icon(
                    Icons.error_outline,
                    color: theme.colorScheme.error,
                  ),
                  title: Text(
                    e is ApiException ? e.message : 'Could not load today.',
                  ),
                  trailing: IconButton(
                    tooltip: 'Retry',
                    icon: const Icon(Icons.refresh),
                    onPressed: () => ref.invalidate(todayProvider),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            const _ApiStatus(),
          ],
        ),
      ),
    );
  }
}

class _DayView extends StatelessWidget {
  const _DayView(this.day);

  final DaySummary day;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (day.isEmpty) {
      return Card(
        key: const Key('today-empty'),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Text('Nothing logged yet today.'),
              const SizedBox(height: 12),
              FilledButton.tonalIcon(
                onPressed: () => context.go(Routes.log),
                icon: const Icon(Icons.edit_note),
                label: const Text('Log a meal or workout'),
              ),
            ],
          ),
        ),
      );
    }

    final kcal = formatNumber(day.kcalIn);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _Stat(
              key: const Key('today-kcal'),
              icon: Icons.local_fire_department_outlined,
              value: day.kcalIncomplete ? '$kcal+' : kcal,
              label: 'kcal eaten',
            ),
            _Stat(
              key: const Key('today-exercise'),
              icon: Icons.directions_run,
              value: formatNumber(day.exerciseMin),
              label: 'active min',
            ),
            _Stat(
              key: const Key('today-water'),
              icon: Icons.water_drop_outlined,
              value: '${day.waterMl}',
              label: 'of ${day.waterGoalMl} ml',
            ),
            if (day.sleepHours > 0)
              _Stat(
                key: const Key('today-sleep'),
                icon: Icons.bedtime_outlined,
                value: formatNumber(day.sleepHours),
                label: 'h sleep',
              ),
          ],
        ),
        if (day.kcalIncomplete)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              '+ some foods have no calorie data yet.',
              style: theme.textTheme.bodySmall,
            ),
          ),
        if (day.meals.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('Meals', style: theme.textTheme.titleMedium),
          for (final m in day.meals)
            Card(
              key: Key('today-meal-${m.id}'),
              child: ListTile(
                leading: const Icon(Icons.restaurant),
                title: Text(m.slot[0].toUpperCase() + m.slot.substring(1)),
                subtitle: Text(m.items.join(', ')),
                trailing: Text(
                  m.kcal == null
                      ? '?'
                      : '${formatNumber(m.kcal!)}${m.kcalIncomplete ? '+' : ''} kcal',
                ),
              ),
            ),
        ],
        if (day.exercises.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('Exercise', style: theme.textTheme.titleMedium),
          for (final e in day.exercises)
            Card(
              key: Key('today-exercise-${e.id}'),
              child: ListTile(
                leading: const Icon(Icons.directions_run),
                title: Text(e.name),
                subtitle: e.detail.isEmpty ? null : Text(e.detail),
              ),
            ),
        ],
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.icon,
    required this.value,
    required this.label,
    super.key,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 160,
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Icon(icon, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(value, style: theme.textTheme.titleLarge),
                    Text(label, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Connection check from Milestone 1. Small; useful while testing on devices.
class _ApiStatus extends ConsumerWidget {
  const _ApiStatus();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final env = ref.watch(envProvider);
    final health = ref.watch(apiHealthProvider);
    final theme = Theme.of(context);
    return ListTile(
      dense: true,
      leading: const Icon(Icons.cloud_outlined),
      title: health.when(
        data: (h) => Text('API: ${h.status}', key: const Key('api-status')),
        loading: () => const Text('API: checking…'),
        error: (e, _) => Text(
          'API error: ${e is ApiException ? e.message : e}',
          key: const Key('api-status'),
          style: TextStyle(color: theme.colorScheme.error),
        ),
      ),
      subtitle: Text(env.apiBaseUrl),
      trailing: IconButton(
        tooltip: 'Retry',
        icon: const Icon(Icons.refresh),
        onPressed: () => ref.invalidate(apiHealthProvider),
      ),
    );
  }
}

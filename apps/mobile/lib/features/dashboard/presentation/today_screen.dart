import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/auth/session_controller.dart';
import '../../../core/config/env.dart';
import '../../health_sync/data/health_source.dart';
import '../../health_sync/presentation/health_sync_controller.dart';
import '../domain/dashboard.dart';
import '../domain/day_summary.dart';
import 'api_health_controller.dart';
import 'entry_editors.dart';
import 'nutrients_card.dart';
import 'today_controller.dart';

/// Today tab: steps and sleep from the phone, plus what was logged by voice/text.
class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(apiHealthProvider);
    // Sync first so the dashboard includes the newest steps.
    await ref.read(healthSyncControllerProvider.notifier).sync(force: true);
    ref.invalidate(todayProvider);
    try {
      await ref.read(todayProvider.future);
    } on Object {
      // Shown by the error card.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final env = ref.watch(envProvider);
    final user = ref.watch(currentUserProvider);
    final day = ref.watch(todayProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(env.appName)),
      body: RefreshIndicator(
        onRefresh: () => _refresh(ref),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Hi ${user?.name ?? ''} 👋',
              style: theme.textTheme.headlineSmall,
            ),
            const _HealthStatus(),
            const SizedBox(height: 12),
            day.when(
              data: (d) => _DashboardView(d),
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

/// "Connect Apple Health" card, or a one-line sync status once connected.
class _HealthStatus extends ConsumerWidget {
  const _HealthStatus();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(healthSyncControllerProvider);
    final name = ref.watch(healthSourceProvider).displayName;
    final theme = Theme.of(context);
    final small = theme.textTheme.bodySmall;

    if (s.canConnect) {
      final install =
          s.availability == HealthAvailability.notInstalled ||
          s.availability == HealthAvailability.updateRequired;
      return Card(
        key: const Key('health-connect'),
        margin: const EdgeInsets.only(top: 12),
        color: theme.colorScheme.secondaryContainer,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                install
                    ? 'Install Health Connect to bring in steps, sleep and '
                          'workouts from your phone or watch.'
                    : 'Connect $name to see your steps, sleep and workouts '
                          'here. Read-only: we never write to it.',
              ),
              if (s.error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    s.error!,
                    style: small?.copyWith(color: theme.colorScheme.error),
                  ),
                ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  key: const Key('health-connect-button'),
                  onPressed: () =>
                      ref.read(healthSyncControllerProvider.notifier).connect(),
                  child: Text(
                    install
                        ? (s.availability == HealthAvailability.updateRequired
                              ? 'Update Health Connect'
                              : 'Install Health Connect')
                        : 'Connect $name',
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    if (!s.connected) return const SizedBox.shrink();

    final String text;
    if (s.syncing) {
      text = 'Syncing $name…';
    } else if (s.error != null) {
      text = s.error!;
    } else if (s.lastSync != null) {
      text = 'Synced from $name ${ago(DateTime.now(), s.lastSync!)}';
    } else {
      text = 'Connected to $name';
    }
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(
        text,
        key: const Key('health-sync-status'),
        style: s.error != null && !s.syncing
            ? small?.copyWith(color: theme.colorScheme.error)
            : small,
      ),
    );
  }
}

class _DashboardView extends StatelessWidget {
  const _DashboardView(this.d);

  final Dashboard d;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final kcal = formatNumber(d.kcalIn);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, c) {
            final w = (c.maxWidth - 8) / 2;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _Tile(
                  key: const Key('today-steps'),
                  width: w,
                  icon: Icons.directions_walk,
                  value: d.steps == null ? '—' : formatThousands(d.steps!),
                  label: 'of ${formatThousands(d.stepGoal)} steps',
                  progress: d.steps == null
                      ? null
                      : progress(d.steps!, d.stepGoal),
                ),
                _Tile(
                  key: const Key('today-kcal'),
                  width: w,
                  icon: Icons.restaurant_outlined,
                  value: d.kcalIncomplete ? '$kcal+' : kcal,
                  label: [
                    d.kcalGoal == null
                        ? 'kcal eaten'
                        : 'of ${formatThousands(d.kcalGoal!)} kcal',
                    if (d.activeKcal != null)
                      '${formatNumber(d.activeKcal!)} burned',
                  ].join(' · '),
                  progress: d.kcalGoal == null
                      ? null
                      : progress(d.kcalIn.round(), d.kcalGoal!),
                ),
                _Tile(
                  key: const Key('today-water'),
                  width: w,
                  icon: Icons.water_drop_outlined,
                  value: '${d.waterMl}',
                  label: 'of ${d.waterGoalMl} ml water',
                  progress: progress(d.waterMl, d.waterGoalMl),
                  onTap: d.water.isEmpty
                      ? null
                      : () => showWaterList(context, d.water),
                ),
                _Tile(
                  key: const Key('today-sleep'),
                  width: w,
                  icon: Icons.bedtime_outlined,
                  value: d.sleep == null ? '—' : formatHours(d.sleep!.hours),
                  label: d.sleep?.start == null
                      ? 'sleep last night'
                      : '${hhmm(d.sleep!.start!)}–${hhmm(d.sleep!.end)}',
                  onTap: d.sleep?.id == null
                      ? null
                      : () => showSleepEditor(
                          context,
                          d.sleep!.id!,
                          d.sleep!.hours,
                        ),
                ),
              ],
            );
          },
        ),
        if (!d.heart.isEmpty) ...[
          const SizedBox(height: 8),
          _HeartCard(d.heart),
        ],
        if (d.kcalIncomplete)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              '+ some foods have no calorie data yet.',
              style: theme.textTheme.bodySmall,
            ),
          ),
        if (d.nextReminder != null) ...[
          const SizedBox(height: 12),
          Card(
            key: const Key('today-next-reminder'),
            margin: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.alarm),
              title: Text('Next: ${d.nextReminder!.label}'),
              trailing: Text(
                whenLabel(DateTime.now(), d.nextReminder!.at),
                style: theme.textTheme.titleMedium,
              ),
              onTap: () => context.go(Routes.schedule),
            ),
          ),
        ],
        if (d.nothingLogged) ...[
          const SizedBox(height: 12),
          Card(
            key: const Key('today-empty'),
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Icon(Icons.mic, size: 40),
                  const SizedBox(height: 8),
                  const Text(
                    'Nothing logged yet today.\nTap the mic and say what you '
                    'ate or did, e.g. "2 rotis and dal for lunch".',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () => context.go(Routes.log),
                    icon: const Icon(Icons.mic),
                    label: const Text('Log a meal or workout'),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (d.mealSlots.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('Meals', style: theme.textTheme.titleMedium),
          for (final slot in d.mealSlots)
            Card(
              key: Key('today-slot-${slot.slot}'),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  children: [
                    ListTile(
                      dense: true,
                      title: Text(
                        slot.title,
                        style: theme.textTheme.titleSmall,
                      ),
                      trailing: Text(
                        '${formatNumber(slot.kcal)}'
                        '${slot.kcalIncomplete ? '+' : ''} kcal',
                      ),
                    ),
                    for (final m in slot.meals)
                      ListTile(
                        key: Key('today-meal-${m.id}'),
                        dense: true,
                        leading: const Icon(Icons.restaurant),
                        title: Text(m.items.join(', ')),
                        onTap: () => showMealEditor(context, m),
                        trailing: slot.meals.length == 1
                            ? null
                            : Text(
                                m.kcal == null
                                    ? '?'
                                    : '${formatNumber(m.kcal!)} kcal',
                              ),
                      ),
                  ],
                ),
              ),
            ),
        ],
        if (d.nutrients.any((n) => n.foodsTotal > 0))
          NutrientsCard(
            key: const Key('today-nutrients'),
            title: 'Vitamins & minerals today',
            rows: [for (final n in d.nutrients) (n.name, n.label)],
            partial: d.nutrients.any((n) => n.foodsCounted < n.foodsTotal),
          ),
        if (d.exercises.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('Exercise', style: theme.textTheme.titleMedium),
          for (final e in d.exercises)
            Card(
              key: Key('today-exercise-${e.id}'),
              child: ListTile(
                leading: Icon(e.synced ? Icons.watch : Icons.directions_run),
                title: Text(e.name),
                subtitle: e.subtitle.isEmpty ? null : Text(e.subtitle),
                onTap: () => e.synced
                    ? ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Synced from your health app. Edit it there.',
                          ),
                        ),
                      )
                    : showExerciseEditor(context, e),
              ),
            ),
        ],
      ],
    );
  }
}

/// Distance, floors and heart numbers from Health. Raw values, no ranges or
/// advice: BoloFit is not a medical device.
class _HeartCard extends StatelessWidget {
  const _HeartCard(this.h);

  final HeartActivity h;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final items = heartActivityLabels(h);
    return Card(
      key: const Key('today-heart'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Activity & heart', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                for (final (icon, text) in items)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 18, color: theme.colorScheme.primary),
                      const SizedBox(width: 6),
                      Text(text),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'From your phone or watch. For your information only, '
              'not medical advice.',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

/// "4.8 km", "7 floors", "58 bpm resting", "74 bpm average", "41 ms HRV (SDNN)".
List<(IconData, String)> heartActivityLabels(HeartActivity h) => [
  if (h.distanceKm != null)
    (Icons.straighten, '${formatNumber(h.distanceKm!)} km'),
  if (h.floors != null)
    (
      Icons.stairs_outlined,
      '${h.floors} ${h.floors == 1 ? 'floor' : 'floors'}',
    ),
  if (h.restingHr != null)
    (Icons.favorite_border, '${h.restingHr} bpm resting'),
  if (h.avgHr != null) (Icons.monitor_heart_outlined, '${h.avgHr} bpm average'),
  if (h.hrvMs != null)
    (
      Icons.timeline,
      '${h.hrvMs!.round()} ms HRV'
          '${h.hrvMethod == null ? '' : ' (${h.hrvMethod!.toUpperCase()})'}',
    ),
];

class _Tile extends StatelessWidget {
  const _Tile({
    required this.width,
    required this.icon,
    required this.value,
    required this.label,
    this.progress,
    this.onTap,
    super.key,
  });

  final double width;
  final IconData icon;
  final String value;
  final String label;
  final double? progress;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: width,
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: theme.colorScheme.primary),
                const SizedBox(height: 6),
                Text(value, style: theme.textTheme.headlineSmall),
                Text(
                  label,
                  style: theme.textTheme.bodySmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (progress != null) ...[
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: progress,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ],
              ],
            ),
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

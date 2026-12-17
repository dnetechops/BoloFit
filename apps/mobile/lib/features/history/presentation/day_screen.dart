import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../dashboard/domain/dashboard.dart';
import '../../dashboard/domain/day_summary.dart';
import '../../dashboard/presentation/entry_editors.dart';
import '../../dashboard/presentation/nutrients_card.dart';
import '../domain/week.dart';
import 'history_controller.dart';
import 'week_screen.dart';
import '../../../app/brand_icons.g.dart';

/// Every entry of one day, opened from the Week tab. Tap an entry to edit it;
/// synced workouts and nights are read-only.
class DayScreen extends ConsumerWidget {
  const DayScreen({required this.date, super.key});

  /// YYYY-MM-DD.
  final String date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final day = ref.watch(historyDayProvider(date));
    return Scaffold(
      appBar: AppBar(title: Text(dayTitle(date))),
      body: day.when(
        data: (d) => _DayView(d),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: ListTile(
                leading: const Icon(Icons.cloud_off),
                title: const Text("Couldn't load this day"),
                subtitle: Text('$e'),
                trailing: TextButton(
                  onPressed: () => ref.invalidate(historyDayProvider(date)),
                  child: const Text('Retry'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DayView extends StatelessWidget {
  const _DayView(this.d);

  final DaySummary d;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget header(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(4, 16, 4, 4),
      child: Text(text, style: theme.textTheme.titleSmall),
    );

    if (d.isEmpty && d.water.isEmpty && d.sleep.isEmpty) {
      return const Center(
        child: Text('Nothing logged this day.', key: Key('day-empty')),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          [
            '${formatThousands(d.kcalIn.round())}'
                '${d.kcalIncomplete ? '+' : ''} kcal in',
            '${formatThousands(d.waterMl)} / '
                '${formatThousands(d.waterGoalMl)} ml water',
            if (d.exerciseMin > 0)
              '${formatNumber(d.exerciseMin)} min exercise',
            if (d.sleepHours > 0) '${formatNumber(d.sleepHours)} h sleep',
          ].join(' · '),
          key: const Key('day-totals'),
          style: theme.textTheme.bodyMedium,
        ),
        if (d.meals.isNotEmpty) header('Meals'),
        for (final m in d.meals)
          Card(
            child: ListTile(
              key: Key('day-meal-${m.id}'),
              title: Text(slotTitle(m.slot)),
              subtitle: m.items.isEmpty ? null : Text(m.items.join(', ')),
              trailing: Text(
                m.kcal == null
                    ? '? kcal'
                    : '${formatNumber(m.kcal!)}'
                          '${m.kcalIncomplete ? '+' : ''} kcal',
              ),
              onTap: () => showMealEditor(context, m),
            ),
          ),
        if (d.macros.any((n) => n.foodsTotal > 0))
          NutrientsCard(
            key: const Key('day-macros'),
            title: 'Protein, carbs & fat',
            rows: [for (final n in d.macros) (n.name, n.label)],
            partial: d.macros.any((n) => n.foodsCounted < n.foodsTotal),
            note: 'Estimates from USDA FoodData Central; dishes use a typical home recipe. Amounts only, not a target.',
          ),
        if (d.nutrients.any((n) => n.foodsTotal > 0))
          NutrientsCard(
            key: const Key('day-nutrients'),
            title: 'Vitamins & minerals',
            rows: [for (final n in d.nutrients) (n.name, n.label)],
            partial: d.nutrients.any((n) => n.foodsCounted < n.foodsTotal),
          ),
        if (d.exercises.isNotEmpty) header('Exercise'),
        for (final e in d.exercises)
          Card(
            child: ListTile(
              key: Key('day-exercise-${e.id}'),
              title: Text(e.name),
              subtitle: e.subtitle.isEmpty ? null : Text(e.subtitle),
              trailing: e.synced
                  ? const Tooltip(
                      message: 'Synced from your phone',
                      child: Icon(Icons.lock_outline),
                    )
                  : const Icon(Icons.edit_outlined),
              onTap: e.synced ? null : () => showExerciseEditor(context, e),
            ),
          ),
        if (d.water.isNotEmpty) header('Water'),
        for (final w in d.water)
          Card(
            child: ListTile(
              key: Key('day-water-${w.id}'),
              leading: const Icon(BrandIcons.water),
              title: Text('${formatThousands(w.ml)} ml'),
              subtitle: Text(hhmm(w.at)),
              trailing: const Icon(Icons.edit_outlined),
              onTap: () => showWaterEditor(context, w),
            ),
          ),
        if (d.sleep.isNotEmpty) header('Sleep'),
        for (final s in d.sleep)
          Card(
            child: ListTile(
              key: Key('day-sleep-${s.id}'),
              leading: const Icon(BrandIcons.sleep),
              title: Text('${formatNumber(s.hours)} h'),
              subtitle: Text(s.synced ? 'Synced from your phone' : 'Logged'),
              trailing: s.synced
                  ? const Icon(Icons.lock_outline)
                  : const Icon(Icons.edit_outlined),
              onTap: s.synced
                  ? null
                  : () =>
                        showSleepEditor(context, s.id, s.hours, title: 'Sleep'),
            ),
          ),
      ],
    );
  }
}

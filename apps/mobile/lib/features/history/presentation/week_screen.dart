import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../dashboard/domain/dashboard.dart';
import '../../dashboard/domain/day_summary.dart';
import '../../dashboard/presentation/nutrients_card.dart';
import '../domain/week.dart';
import 'history_controller.dart';
import '../../../app/brand_icons.g.dart';

/// Week tab: calories per day as bars, daily averages, and one row per day.
class WeekScreen extends ConsumerStatefulWidget {
  const WeekScreen({super.key});

  @override
  ConsumerState<WeekScreen> createState() => _WeekScreenState();
}

class _WeekScreenState extends ConsumerState<WeekScreen> {
  /// Any date in the shown week; "today" until the user pages.
  String _date = 'today';

  @override
  Widget build(BuildContext context) {
    final week = ref.watch(weekProvider(_date));
    final w = week.value;

    return Scaffold(
      appBar: AppBar(title: const Text('Week')),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(weekProvider(_date));
          try {
            await ref.read(weekProvider(_date).future);
          } on Object {
            // Shown by the error card.
          }
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                IconButton(
                  key: const Key('week-prev'),
                  tooltip: 'Previous week',
                  icon: const Icon(Icons.chevron_left),
                  onPressed: w == null
                      ? null
                      : () => setState(() => _date = shiftWeeks(w.start, -1)),
                ),
                Expanded(
                  child: Text(
                    w == null
                        ? ''
                        : w.isCurrent
                        ? 'This week'
                        : weekRange(w.start, w.end),
                    key: const Key('week-title'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  key: const Key('week-next'),
                  tooltip: 'Next week',
                  icon: const Icon(Icons.chevron_right),
                  onPressed: w == null || w.isCurrent
                      ? null
                      : () => setState(() => _date = shiftWeeks(w.start, 1)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            week.when(
              data: (w) => _WeekView(w),
              loading: () => const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Card(
                child: ListTile(
                  leading: const Icon(Icons.cloud_off),
                  title: const Text("Couldn't load this week"),
                  subtitle: Text('$e'),
                  trailing: TextButton(
                    onPressed: () => ref.invalidate(weekProvider(_date)),
                    child: const Text('Retry'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeekView extends StatelessWidget {
  const _WeekView(this.week);

  final Week week;

  void _open(BuildContext context, WeekDay d) =>
      context.push(Routes.weekDay(d.date));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final a = week.averages;
    String avg(double? v, String Function(double) f) => v == null ? '–' : f(v);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  week.kcalGoal == null
                      ? 'Calories in'
                      : 'Calories in · goal ${formatThousands(week.kcalGoal!)}',
                  key: const Key('week-kcal-title'),
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 12),
                _KcalBars(week, onTap: (d) => _open(context, d)),
              ],
            ),
          ),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Daily average', style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                Wrap(
                  key: const Key('week-averages'),
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _Stat(
                      BrandIcons.nutrition,
                      avg(
                        a.kcalIn,
                        (v) => '${formatThousands(v.round())} kcal',
                      ),
                    ),
                    _Stat(
                      BrandIcons.water,
                      avg(a.waterMl, (v) => '${formatThousands(v.round())} ml'),
                    ),
                    _Stat(
                      BrandIcons.activity,
                      avg(
                        a.steps,
                        (v) => '${formatThousands(v.round())} steps',
                      ),
                    ),
                    _Stat(
                      BrandIcons.sleep,
                      avg(a.sleepHours, (v) => '${formatNumber(v)} h sleep'),
                    ),
                    _Stat(
                      Icons.fitness_center,
                      avg(a.exerciseMin, (v) => '${formatNumber(v)} min'),
                    ),
                    // Only with a watch / Health data: no empty chips otherwise.
                    if (a.distanceKm != null)
                      _Stat(
                        Icons.straighten,
                        '${formatNumber(a.distanceKm!)} km',
                      ),
                    if (a.restingHr != null)
                      _Stat(
                        BrandIcons.heartRate,
                        '${a.restingHr!.round()} bpm resting',
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (week.summary != null &&
            week.summary!.daysSoFar > 0 &&
            !week.isEmpty)
          Card(
            key: const Key('week-summary'),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    week.isCurrent ? 'This week so far' : 'That week',
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  for (final l in week.summary!.lines)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(l),
                    ),
                ],
              ),
            ),
          ),
        if (week.macros.any((n) => n.amount != null))
          NutrientsCard(
            key: const Key('week-macros'),
            title: 'Protein, carbs & fat, daily average',
            rows: [for (final n in week.macros) (n.name, n.label)],
            partial: week.macros.any((n) => n.incomplete),
            note: 'Estimates from USDA FoodData Central; dishes use a typical home recipe. Amounts only, not a target.',
          ),
        if (week.nutrients.any((n) => n.amount != null))
          NutrientsCard(
            key: const Key('week-nutrients'),
            title: 'Vitamins & minerals, daily average',
            rows: [for (final n in week.nutrients) (n.name, n.label)],
            partial: week.nutrients.any((n) => n.incomplete),
          ),
        if (week.isEmpty)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Nothing logged this week yet.',
              key: Key('week-empty'),
              textAlign: TextAlign.center,
            ),
          ),
        for (final d in week.days.reversed.where((d) => !d.future))
          Card(
            child: ListTile(
              key: Key('week-day-${d.date}'),
              title: Text(dayTitle(d.date)),
              subtitle: Text(daySummaryLine(d)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _open(context, d),
            ),
          ),
      ],
    );
  }
}

/// "1,000+ kcal · 750 ml · 30 min · 7.5 h sleep · 9,000 steps", or "Nothing logged".
String daySummaryLine(WeekDay d) {
  final parts = [
    if (d.meals > 0)
      '${formatThousands(d.kcalIn)}${d.kcalIncomplete ? '+' : ''} kcal',
    if (d.waterMl > 0) '${formatThousands(d.waterMl)} ml',
    if (d.exerciseMin > 0) '${d.exerciseMin} min',
    if (d.sleepHours != null) '${formatNumber(d.sleepHours!)} h sleep',
    if (d.steps != null) '${formatThousands(d.steps!)} steps',
    if (d.distanceKm != null) '${formatNumber(d.distanceKm!)} km',
  ];
  return parts.isEmpty ? 'Nothing logged' : parts.join(' · ');
}

class _Stat extends StatelessWidget {
  const _Stat(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) =>
      Chip(avatar: Icon(icon, size: 18), label: Text(text));
}

/// Seven bars scaled to the week's biggest day. Future days are blank.
class _KcalBars extends StatelessWidget {
  const _KcalBars(this.week, {required this.onTap});

  final Week week;
  final void Function(WeekDay) onTap;

  static const _height = 120.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final max = week.maxKcal;
    final goal = week.kcalGoal;
    final bars = SizedBox(
      height: _height + 44,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final d in week.days)
            Expanded(
              child: InkWell(
                key: Key('week-bar-${d.date}'),
                onTap: d.future ? null : () => onTap(d),
                borderRadius: BorderRadius.circular(8),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      d.meals > 0 ? formatThousands(d.kcalIn) : '',
                      style: theme.textTheme.labelSmall,
                      maxLines: 1,
                    ),
                    const SizedBox(height: 4),
                    Container(
                      width: 22,
                      height: max == 0 ? 2 : 2 + (_height - 2) * d.kcalIn / max,
                      decoration: BoxDecoration(
                        color: d.future
                            ? theme.colorScheme.surfaceContainerHighest
                            : theme.colorScheme.primary,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      weekdayShort(d.date),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: d.future
                            ? theme.colorScheme.outline
                            : theme.colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
    if (goal == null || max == 0) return bars;
    // Goal line: bar bottoms sit 20 px (weekday label) above the box bottom.
    final y = 20 + 2 + (_height - 2) * goal / max;
    return Stack(
      children: [
        bars,
        Positioned(
          left: 0,
          right: 0,
          bottom: y,
          child: IgnorePointer(
            child: Container(
              key: const Key('week-kcal-goal-line'),
              height: 1.5,
              color: theme.colorScheme.tertiary,
            ),
          ),
        ),
      ],
    );
  }
}

/// Meal slot title, e.g. "Breakfast".
String slotTitle(String slot) =>
    slot.isEmpty ? slot : slot[0].toUpperCase() + slot.substring(1);

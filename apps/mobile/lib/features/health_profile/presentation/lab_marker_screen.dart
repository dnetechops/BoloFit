import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_exception.dart';
import '../domain/health_profile.dart';
import 'health_profile_controller.dart';
import 'health_sheets.dart';
import 'trend_chart.dart';

/// Every result of one test over time. Tap to edit; delete from the list.
class LabMarkerScreen extends ConsumerWidget {
  const LabMarkerScreen({required this.marker, super.key});

  final String marker;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(biomarkersProvider).value ?? const [];
    final results = ref.watch(labResultsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(markerName(marker, catalog))),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('marker-add'),
        onPressed: () => showLabSheet(context, marker: marker),
        icon: const Icon(Icons.add),
        label: const Text('Add result'),
      ),
      body: results.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (all) {
          final mine = [
            for (final r in all)
              if (r.marker == marker) r,
          ];
          if (mine.isEmpty) {
            return const Center(child: Text('No results for this test.'));
          }
          final latest = mine.first;
          // Chart in the standard unit, so reports in different units line up.
          final chart = [
            for (final r in mine.reversed) (parseYmd(r.takenOn), r.valueStd),
          ];
          final sameUnit = mine.every((r) => r.unit == latest.unit);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: [
              Text(
                '${fmtLab(latest.value)} ${latest.unit}',
                key: const Key('marker-latest'),
                style: theme.textTheme.headlineMedium,
              ),
              Text(
                [longDate(latest.takenOn), ?flagLabel(latest.flag)].join(' · '),
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              if (mine.length > 1)
                TrendChart(
                  points: chart,
                  // Shade the lab's range only when every point shares its unit.
                  bandLow: sameUnit && latest.unit == latest.standardUnit
                      ? latest.refLow
                      : null,
                  bandHigh: sameUnit && latest.unit == latest.standardUnit
                      ? latest.refHigh
                      : null,
                ),
              const SizedBox(height: 8),
              for (final r in mine)
                Card(
                  child: ListTile(
                    key: Key('result-${r.id}'),
                    title: Text('${fmtLab(r.value)} ${r.unit}'),
                    subtitle: Text(
                      [
                        longDate(r.takenOn),
                        if (rangeLabel(r) != null) 'lab range ${rangeLabel(r)}',
                        ?r.labName,
                        ?r.note,
                      ].join('\n'),
                    ),
                    isThreeLine: true,
                    onTap: () => showLabSheet(context, existing: r),
                    trailing: IconButton(
                      key: Key('result-delete-${r.id}'),
                      tooltip: 'Delete',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _delete(context, ref, r),
                    ),
                  ),
                ),
              _FoodsCard(marker: marker),
              const SizedBox(height: 8),
              const Text(
                "Not medical advice. Compared only with your lab's own range.",
                textAlign: TextAlign.center,
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, LabResult r) async {
    final ok = await confirmDialog(
      context,
      title: 'Delete this result?',
      body: 'The ${longDate(r.takenOn)} result will be removed.',
      action: 'Delete',
      confirmKey: const Key('result-delete-confirm'),
    );
    if (!ok) return;
    try {
      await ref.read(healthProfileActionsProvider).deleteLab(r.id);
    } on ApiException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }
}

/// Foods with the nutrient this test relates to. Shown the same way whatever
/// the result: information, never a recommendation.
class _FoodsCard extends ConsumerWidget {
  const _FoodsCard({required this.marker});

  final String marker;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(foodSourcesProvider(marker)).value;
    if (s == null || s.nutrientName == null || s.foods.isEmpty) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    return Card(
      key: const Key('marker-foods'),
      margin: const EdgeInsets.only(top: 16),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Foods with ${s.inSentence}',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            for (final f in s.foods)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(child: Text(f.title)),
                    Text(
                      f.amount(s.unit!),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            Text(
              [
                if (s.foods.any((f) => f.recipe))
                  '* Dish, from a typical home recipe; yours may differ.',
                'General nutrition facts from ${s.source}, not advice for '
                    'your result. Ask your doctor before changing your diet '
                    'or taking supplements.',
              ].join(' '),
              key: const Key('marker-foods-note'),
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

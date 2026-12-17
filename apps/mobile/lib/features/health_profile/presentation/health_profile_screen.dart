import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_exception.dart';
import '../../dashboard/domain/day_summary.dart' show formatNumber;
import '../domain/health_profile.dart';
import '../domain/vitals.dart';
import 'health_profile_controller.dart';
import 'health_sheets.dart';
import 'scan_report.dart';
import 'trend_chart.dart';
import '../../../app/brand_icons.g.dart';

/// Profile → Health profile: weight history, and lab results behind consent.
class HealthProfileScreen extends ConsumerWidget {
  const HealthProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final labs = ref.watch(healthConsentProvider).value?.granted ?? false;
    final vitals = ref.watch(vitalsConsentProvider).value?.granted ?? false;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Health profile'),
        actions: [
          if (labs || vitals)
            PopupMenuButton<String>(
              key: const Key('health-menu'),
              onSelected: (v) => v == 'vitals'
                  ? _withdrawVitals(context, ref)
                  : _withdraw(context, ref),
              itemBuilder: (_) => [
                if (labs)
                  const PopupMenuItem(
                    key: Key('labs-withdraw'),
                    value: 'withdraw',
                    child: Text('Turn off lab results'),
                  ),
                if (vitals)
                  const PopupMenuItem(
                    key: Key('vitals-withdraw'),
                    value: 'vitals',
                    child: Text('Turn off vitals'),
                  ),
              ],
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(weightHistoryProvider);
          ref.invalidate(bodyFatHistoryProvider);
          ref.invalidate(healthConsentProvider);
          ref.invalidate(labResultsProvider);
          ref.invalidate(vitalsConsentProvider);
          ref.invalidate(vitalsProvider);
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: const [
            _WeightCard(),
            SizedBox(height: 8),
            _LabsCard(),
            SizedBox(height: 8),
            _VitalsCard(),
            SizedBox(height: 16),
            Text(
              "Not medical advice. Lab values are compared only with the range "
              'printed on your own report, and vitals are shown as recorded. '
              'Talk to your doctor about what they mean for you.',
              key: Key('health-disclaimer'),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _withdraw(BuildContext context, WidgetRef ref) async {
    final ok = await confirmDialog(
      context,
      title: 'Turn off lab results?',
      body:
          'All your lab results will be erased now. This cannot be undone. '
          'Export your data first if you want a copy.',
      action: 'Erase and turn off',
      confirmKey: const Key('labs-withdraw-confirm'),
    );
    if (!ok) return;
    try {
      await ref.read(healthProfileActionsProvider).withdrawConsent();
    } on ApiException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }
}

Future<void> _withdrawVitals(BuildContext context, WidgetRef ref) async {
  final ok = await confirmDialog(
    context,
    title: 'Turn off vitals?',
    body:
        'All your vitals will be erased now and no longer read from your '
        'phone. This cannot be undone. Export your data first if you want a '
        'copy.',
    action: 'Erase and turn off',
    confirmKey: const Key('vitals-withdraw-confirm'),
  );
  if (!ok) return;
  try {
    await ref.read(healthProfileActionsProvider).withdrawVitals();
  } on ApiException catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }
}

/// Vitals from Health, behind their own consent. Latest of each, raw values.
class _VitalsCard extends ConsumerWidget {
  const _VitalsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final consent = ref.watch(vitalsConsentProvider);
    final theme = Theme.of(context);
    return Card(
      key: const Key('vitals-card'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: consent.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => _ErrorTile(
            "Couldn't load your vitals",
            () => ref.invalidate(vitalsConsentProvider),
          ),
          data: (c) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Vitals', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              if (!c.granted) ...[
                const Text(
                  'Bring in blood pressure, blood glucose, blood oxygen, '
                  'breathing rate and body temperature from your devices, '
                  'through Apple Health or Health Connect.',
                ),
                const SizedBox(height: 12),
                FilledButton(
                  key: const Key('vitals-enable'),
                  onPressed: () => showConsentSheet(context, vitals: true),
                  child: const Text('Turn on vitals'),
                ),
              ] else
                const _VitalList(),
            ],
          ),
        ),
      ),
    );
  }
}

class _VitalList extends ConsumerWidget {
  const _VitalList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unit = ref.watch(glucoseUnitProvider);
    return ref
        .watch(vitalsProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => _ErrorTile(
            "Couldn't load your vitals",
            () => ref.invalidate(vitalsProvider),
          ),
          data: (all) {
            final latest = latestByKind(all);
            if (latest.isEmpty) {
              return const Text(
                'No readings yet. They appear here after your next sync '
                'from Apple Health or Health Connect.',
                key: Key('vitals-empty'),
              );
            }
            return Column(
              children: [
                for (final r in latest)
                  ListTile(
                    key: Key('vital-${r.kind}'),
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(vitalKinds[r.kind]!),
                    subtitle: Text(vitalWhen(r)),
                    trailing: Text(
                      formatVital(r, unit),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    onTap: () =>
                        context.push('/profile/health/vital/${r.kind}'),
                  ),
              ],
            );
          },
        );
  }
}

class _ErrorTile extends StatelessWidget {
  const _ErrorTile(this.message, this.onRetry);

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: const Icon(Icons.cloud_off),
    title: Text(message),
    trailing: TextButton(onPressed: onRetry, child: const Text('Retry')),
  );
}

class _WeightCard extends ConsumerWidget {
  const _WeightCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(weightHistoryProvider);
    final fat = ref.watch(bodyFatHistoryProvider).value ?? const [];
    final unit = ref.watch(weightUnitProvider);
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: history.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => _ErrorTile(
            "Couldn't load your weight",
            () => ref.invalidate(weightHistoryProvider),
          ),
          data: (h) {
            final change = weightChange(h, unit);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('Weight', style: theme.textTheme.titleMedium),
                    const Spacer(),
                    FilledButton.tonalIcon(
                      key: const Key('weight-add'),
                      onPressed: () => showWeightSheet(context),
                      icon: const Icon(Icons.add),
                      label: const Text('Add'),
                    ),
                  ],
                ),
                if (h.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'No weights yet. Add one to start your history.',
                      key: Key('weight-empty'),
                    ),
                  )
                else ...[
                  Text(
                    formatWeight(h.last.valueMetric, unit),
                    key: const Key('weight-latest'),
                    style: theme.textTheme.headlineMedium,
                  ),
                  Text(
                    [
                      longDate(h.last.measuredOn),
                      if (change != null)
                        '$change since ${longDate(h.first.measuredOn)}',
                    ].join(' · '),
                    key: const Key('weight-change'),
                    style: theme.textTheme.bodySmall,
                  ),
                  if (fat.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        'Body fat ${formatNumber(fat.last.valueMetric)}% · '
                        '${longDate(fat.last.measuredOn)}'
                        '${fat.last.syncedFrom == null ? '' : ' · from ${fat.last.syncedFrom}'}',
                        key: const Key('body-fat-latest'),
                      ),
                    ),
                  const SizedBox(height: 12),
                  TrendChart(
                    points: [
                      for (final m in h)
                        (parseYmd(m.measuredOn), unit.fromKg(m.valueMetric)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  for (final m in h.reversed.take(5))
                    ListTile(
                      key: Key('weight-${m.id}'),
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(formatWeight(m.valueMetric, unit)),
                      subtitle: Text(
                        m.syncedFrom == null
                            ? longDate(m.measuredOn)
                            : '${longDate(m.measuredOn)} · from ${m.syncedFrom}',
                      ),
                      trailing: IconButton(
                        key: Key('weight-delete-${m.id}'),
                        tooltip: 'Delete',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _delete(context, ref, m),
                      ),
                    ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    BodyMeasurement m,
  ) async {
    final ok = await confirmDialog(
      context,
      title: 'Delete this weight?',
      body: '${longDate(m.measuredOn)} will be removed from your history.',
      action: 'Delete',
      confirmKey: const Key('weight-delete-confirm'),
    );
    if (!ok) return;
    try {
      await ref.read(healthProfileActionsProvider).deleteWeight(m.id);
    } on ApiException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }
}

class _LabsCard extends ConsumerWidget {
  const _LabsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final consent = ref.watch(healthConsentProvider);
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: consent.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => _ErrorTile(
            "Couldn't load your lab results",
            () => ref.invalidate(healthConsentProvider),
          ),
          data: (c) => c.granted
              ? const _LabList()
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Lab results', style: theme.textTheme.titleMedium),
                    const SizedBox(height: 8),
                    const Text(
                      'Keep your vitamin D, B12, iron, blood sugar, cholesterol '
                      'and thyroid results in one place, and see how they '
                      'change over time.',
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      key: const Key('labs-enable'),
                      onPressed: () => showConsentSheet(context),
                      child: const Text('Turn on lab results'),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _LabList extends ConsumerWidget {
  const _LabList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final results = ref.watch(labResultsProvider);
    final catalog = ref.watch(biomarkersProvider).value ?? const [];
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Lab results',
                style: theme.textTheme.titleMedium,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            TextButton.icon(
              key: const Key('lab-scan'),
              onPressed: () => startReportScan(context, ref),
              icon: const Icon(BrandIcons.reportScan),
              label: const Text('Scan'),
            ),
            const SizedBox(width: 4),
            FilledButton.tonalIcon(
              key: const Key('lab-add'),
              onPressed: () => showLabSheet(context),
              icon: const Icon(Icons.add),
              label: const Text('Add'),
            ),
          ],
        ),
        results.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => _ErrorTile(
            "Couldn't load your lab results",
            () => ref.invalidate(labResultsProvider),
          ),
          data: (all) {
            final latest = latestPerMarker(all, catalog);
            if (latest.isEmpty) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'No results yet. Add one from your latest report.',
                  key: Key('labs-empty'),
                ),
              );
            }
            return Column(
              children: [
                for (final r in latest)
                  ListTile(
                    key: Key('lab-${r.marker}'),
                    contentPadding: EdgeInsets.zero,
                    title: Text(markerName(r.marker, catalog)),
                    subtitle: Text(
                      [longDate(r.takenOn), ?flagLabel(r.flag)].join(' · '),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${fmtLab(r.value)} ${r.unit}',
                          style: theme.textTheme.titleSmall,
                        ),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                    onTap: () =>
                        context.push('/profile/health/lab/${r.marker}'),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

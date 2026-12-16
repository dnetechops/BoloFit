import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/vitals.dart';
import 'health_profile_controller.dart';
import 'trend_chart.dart';

/// One vital over 30 days, 90 days or a year: chart, average / lowest /
/// highest, and every reading. Values as recorded: no ranges or advice.
class VitalScreen extends ConsumerStatefulWidget {
  const VitalScreen({required this.kind, super.key});

  final String kind;

  @override
  ConsumerState<VitalScreen> createState() => _VitalScreenState();
}

class _VitalScreenState extends ConsumerState<VitalScreen> {
  int _days = 90;

  @override
  Widget build(BuildContext context) {
    final kind = widget.kind;
    final unit = ref.watch(glucoseUnitProvider);
    final history = ref.watch(vitalHistoryProvider((kind, _days)));
    final theme = Theme.of(context);
    final bp = kind == 'bp';

    return Scaffold(
      appBar: AppBar(title: Text(vitalKinds[kind] ?? 'Vital')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<int>(
            key: const Key('vital-period'),
            segments: [
              for (final d in vitalPeriods)
                ButtonSegment(
                  value: d,
                  label: Text(d == 365 ? '1 year' : '$d days'),
                ),
            ],
            selected: {_days},
            onSelectionChanged: (s) => setState(() => _days = s.first),
          ),
          const SizedBox(height: 16),
          ...history.when(
            loading: () => const [Center(child: CircularProgressIndicator())],
            error: (e, _) => [
              ListTile(
                leading: const Icon(Icons.cloud_off),
                title: const Text("Couldn't load these readings"),
                trailing: TextButton(
                  onPressed: () =>
                      ref.invalidate(vitalHistoryProvider((kind, _days))),
                  child: const Text('Retry'),
                ),
              ),
            ],
            data: (rs) {
              if (rs.isEmpty) {
                return [
                  Text(
                    'No readings in this period.',
                    key: const Key('vital-history-empty'),
                    style: theme.textTheme.bodyLarge,
                  ),
                ];
              }
              final oldestFirst = rs.reversed.toList();
              String n(double v) => vitalNumber(kind, v, unit);
              final s = vitalStats(rs)!;
              final s2 = bp ? vitalStats(rs, second: true) : null;
              String stat(double Function(VitalStats) f) =>
                  s2 == null ? n(f(s)) : '${n(f(s))}/${n(f(s2))}';
              return [
                Text(
                  formatVital(rs.first, unit),
                  key: const Key('vital-latest'),
                  style: theme.textTheme.headlineMedium,
                ),
                Text(
                  'Latest · ${vitalWhen(rs.first)}',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                if (rs.length > 1)
                  TrendChart(
                    key: const Key('vital-chart'),
                    height: 160,
                    points: [
                      for (final r in oldestFirst) (r.measuredAt, r.value),
                    ],
                    points2: bp
                        ? [
                            for (final r in oldestFirst)
                              if (r.value2 != null) (r.measuredAt, r.value2!),
                          ]
                        : const [],
                  ),
                if (bp && rs.length > 1)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Upper line systolic, lower line diastolic.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                const SizedBox(height: 12),
                Wrap(
                  key: const Key('vital-stats'),
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (label, f)
                        in <(String, double Function(VitalStats))>[
                          ('Average', (x) => x.avg),
                          ('Lowest', (x) => x.min),
                          ('Highest', (x) => x.max),
                        ])
                      Chip(label: Text('$label ${stat(f)}')),
                    Chip(
                      label: Text(
                        '${rs.length} ${rs.length == 1 ? 'reading' : 'readings'}',
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    'In ${vitalUnit(kind, unit)}, over the period shown.'
                    '${bp ? ' Systolic and diastolic each counted on their own.' : ''}',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
                const SizedBox(height: 8),
                for (final r in rs)
                  ListTile(
                    key: Key('vital-reading-${r.id}'),
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(formatVital(r, unit)),
                    subtitle: Text(vitalWhen(r)),
                  ),
              ];
            },
          ),
          const SizedBox(height: 16),
          Text(
            'Shown as recorded by your devices. Not medical advice: talk to '
            'your doctor about what your readings mean for you.',
            key: const Key('vital-disclaimer'),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

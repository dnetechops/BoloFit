import 'package:bolofit/features/health_sync/domain/health_records.dart';
import 'package:flutter_test/flutter_test.dart';

SleepSample nap(String id, String from, String to) =>
    SleepSample(id: id, start: DateTime.parse(from), end: DateTime.parse(to));

void main() {
  group('mergeSleep', () {
    test('joins iOS stage samples into one night, excluding awake gaps', () {
      final nights = mergeSleep([
        nap('a', '2026-12-14 23:00', '2026-12-15 01:00'), // core
        nap('b', '2026-12-15 01:00', '2026-12-15 02:30'), // deep
        // 20 min awake, then
        nap('c', '2026-12-15 02:50', '2026-12-15 06:50'), // core + REM
      ]);
      expect(nights, hasLength(1));
      final n = nights.single;
      expect(n.start, DateTime.parse('2026-12-14 23:00'));
      expect(n.end, DateTime.parse('2026-12-15 06:50'));
      expect(n.hours, closeTo(7.5, 0.001));
    });

    test('a gap over an hour starts a new session (nap)', () {
      final s = mergeSleep([
        nap('n', '2026-12-15 14:00', '2026-12-15 14:40'),
        nap('a', '2026-12-14 23:00', '2026-12-15 06:30'),
      ]);
      expect([for (final x in s) x.hours], [7.5, closeTo(0.667, 0.001)]);
    });

    test('overlapping samples from two apps are not double counted', () {
      final s = mergeSleep([
        nap('watch', '2026-12-14 23:00', '2026-12-15 06:00'),
        nap('phone', '2026-12-15 01:00', '2026-12-15 07:00'),
      ]).single;
      expect(s.hours, 8);
    });

    test('drops fragments under 15 minutes and broken samples', () {
      expect(
        mergeSleep([
          nap('x', '2026-12-15 12:00', '2026-12-15 12:10'),
          nap('y', '2026-12-15 10:00', '2026-12-15 09:00'),
        ]),
        isEmpty,
      );
    });

    test('the id is the start, so a night that grows keeps its id', () {
      final early = mergeSleep([
        nap('a', '2026-12-14 23:00', '2026-12-15 03:00'),
      ]);
      final later = mergeSleep([
        nap('a', '2026-12-14 23:00', '2026-12-15 03:00'),
        nap('b', '2026-12-15 03:10', '2026-12-15 07:00'),
      ]);
      expect(later.single.externalId, early.single.externalId);
      expect(later.single.toJson()['hours'], closeTo(7.83, 0.01));
    });
  });

  test('workoutName', () {
    expect(workoutName('RUNNING'), 'Running');
    expect(
      workoutName('TRADITIONAL_STRENGTH_TRAINING'),
      'Traditional strength training',
    );
    expect(workoutName('OTHER'), 'Workout');
  });

  group('syncWindow', () {
    final now = DateTime(2026, 12, 15, 10, 30);

    test('first sync reads the last 7 days', () {
      final w = syncWindow(now, null);
      expect(w.from, DateTime(2026, 12, 9));
      expect(w.to, now);
      expect(daysBetween(w.from, w.to), hasLength(7));
    });

    test('later syncs re-read from the day before the last sync', () {
      final w = syncWindow(now, DateTime(2026, 12, 15, 8));
      expect(w.from, DateTime(2026, 12, 14));
    });

    test('never further back than 7 days', () {
      final w = syncWindow(now, DateTime(2026, 11, 1));
      expect(w.from, DateTime(2026, 12, 9));
    });
  });

  test('daysBetween crosses month ends by calendar day', () {
    expect(daysBetween(DateTime(2026, 2, 27, 9), DateTime(2026, 3, 1, 1)), [
      DateTime(2026, 2, 27),
      DateTime(2026, 2, 28),
      DateTime(2026, 3, 1),
    ]);
  });

  test('isoWithOffset always carries the device offset', () {
    final s = isoWithOffset(DateTime(2026, 12, 15, 7, 5, 9));
    expect(s, matches(RegExp(r'^2026-12-15T07:05:09[+-]\d\d:\d\d$')));
    expect(
      DateTime.parse(s).isAtSameMomentAs(DateTime(2026, 12, 15, 7, 5, 9)),
      isTrue,
    );
  });

  test('DailyMetric and WorkoutRecord JSON', () {
    expect(
      DailyMetric(
        day: DateTime(2026, 12, 5),
        steps: 812,
        activeKcal: 210.46,
      ).toJson(),
      {
        'day': '2026-12-05',
        'steps': 812,
        'active_kcal': 210.5,
        'distance_km': null,
        'floors': null,
        'resting_hr': null,
        'avg_hr': null,
        'hrv_ms': null,
      },
    );
    expect(
      DailyMetric(
        day: DateTime(2026, 12, 5),
        distanceKm: 4.8249,
        floors: 7,
        restingHr: 58,
        avgHr: 74,
        hrvMs: 41.26,
      ).toJson(),
      containsPair('distance_km', 4.82),
    );
    expect(DailyMetric(day: DateTime(2026, 12, 5)).isEmpty, isTrue);
    expect(DailyMetric(day: DateTime(2026, 12, 5), hrvMs: 30).isEmpty, isFalse);
    final w = WorkoutRecord(
      externalId: 'HK-1',
      name: 'Running',
      start: DateTime(2026, 12, 15, 6, 30),
      end: DateTime(2026, 12, 15, 7, 5),
      distanceKm: 5.2049,
    ).toJson();
    expect(w['distance_km'], 5.2);
    expect(w['started_at'], startsWith('2026-12-15T06:30:00'));
  });

  test('aggregateByDay: sum, average and the last reading per local day', () {
    final samples = [
      NumericSample(DateTime(2026, 12, 14, 9), 3),
      NumericSample(DateTime(2026, 12, 14, 18), 5),
      NumericSample(DateTime(2026, 12, 15, 7), 60),
      NumericSample(DateTime(2026, 12, 15, 6), 56),
    ];
    final d14 = DateTime(2026, 12, 14);
    final d15 = DateTime(2026, 12, 15);
    expect(aggregateByDay(samples, DayAgg.sum)[d14], 8);
    expect(aggregateByDay(samples, DayAgg.average)[d15], 58);
    // "last" is by time, not list order.
    expect(aggregateByDay(samples, DayAgg.last)[d15], 60);
    expect(aggregateByDay(const [], DayAgg.sum), isEmpty);
  });

  test('dailyBody: last weighing per day; body fat always a percent', () {
    final rows = dailyBody(
      weightKg: [
        NumericSample(DateTime(2026, 12, 14, 7), 71.6),
        NumericSample(DateTime(2026, 12, 14, 21), 71.9),
        NumericSample(DateTime(2026, 12, 15, 7), 71.2),
      ],
      bodyFat: [
        NumericSample(DateTime(2026, 12, 14, 7), 0.225), // HealthKit fraction
        NumericSample(DateTime(2026, 12, 16, 7), 22.1), // Health Connect %
      ],
    );
    expect(
      [for (final r in rows) r.toJson()],
      [
        {'day': '2026-12-14', 'weight_kg': 71.9, 'body_fat_pct': 22.5},
        {'day': '2026-12-15', 'weight_kg': 71.2, 'body_fat_pct': null},
        {'day': '2026-12-16', 'weight_kg': null, 'body_fat_pct': 22.1},
      ],
    );
  });

  test('vitals: daily SpO2 average as a percent, BP paired, spot readings', () {
    final spo2 = dailyAverages('spo2', [
      NumericSample(DateTime(2026, 12, 14, 2), 0.96),
      NumericSample(DateTime(2026, 12, 14, 4), 0.98),
    ]);
    expect(spo2.single.toJson(), {
      'external_id': 'spo2-2026-12-14',
      'kind': 'spo2',
      'value': 97.0,
      'value2': null,
      'measured_at': startsWith('2026-12-14T23:59:00'),
    });
    // Health Connect already sends a percent.
    expect(
      dailyAverages('spo2', [
        NumericSample(DateTime(2026, 12, 14), 95),
      ]).single.value,
      95,
    );

    final t = DateTime(2026, 12, 15, 8, 5);
    final bp = pairBloodPressure(
      [
        NumericSample(t, 128),
        NumericSample(t.add(const Duration(hours: 1)), 140),
      ],
      [NumericSample(t, 82)],
    );
    expect(bp, hasLength(1), reason: 'a half without its pair is dropped');
    expect(bp.single.toJson(), containsPair('value2', 82.0));
    expect(bp.single.externalId, 'bp-${t.toUtc().millisecondsSinceEpoch}');

    final g = spotReadings('glucose', [NumericSample(t, 104)]).single;
    expect(g.kind, 'glucose');
    expect(g.toJson()['value'], 104.0);
  });
}

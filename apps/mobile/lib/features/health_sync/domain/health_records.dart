/// What the phone reads from HealthKit / Health Connect, shaped for POST /health-sync/*.
/// Pure Dart: no plugin types here, so all of it is unit-tested.
library;

/// `healthkit` or `health_connect` (HealthSource in openapi.yaml).
typedef HealthSourceId = String;

/// What the phone recorded for one LOCAL calendar day. Every number is
/// optional: a phone without a watch has no heart data, and the user can deny
/// any single permission.
class DailyMetric {
  const DailyMetric({
    required this.day,
    this.steps,
    this.activeKcal,
    this.distanceKm,
    this.floors,
    this.restingHr,
    this.avgHr,
    this.hrvMs,
  });

  /// Local midnight of the day.
  final DateTime day;
  final int? steps;
  final double? activeKcal;
  final double? distanceKm;
  final int? floors;

  /// Beats per minute.
  final int? restingHr;
  final int? avgHr;

  /// SDNN on iOS, RMSSD on Android (the API knows which from the source).
  final double? hrvMs;

  bool get isEmpty =>
      steps == null &&
      activeKcal == null &&
      distanceKm == null &&
      floors == null &&
      restingHr == null &&
      avgHr == null &&
      hrvMs == null;

  Map<String, dynamic> toJson() => {
    'day': formatDay(day),
    'steps': steps,
    'active_kcal': _round(activeKcal, 1),
    'distance_km': _round(distanceKm, 2),
    'floors': floors,
    'resting_hr': restingHr,
    'avg_hr': avgHr,
    'hrv_ms': _round(hrvMs, 1),
  };
}

double? _round(double? v, int digits) =>
    v == null ? null : double.parse(v.toStringAsFixed(digits));

/// One timestamped number (a heart-rate reading, a floor count, a weighing).
class NumericSample {
  const NumericSample(this.at, this.value);

  final DateTime at;
  final double value;
}

enum DayAgg { sum, average, last }

/// Groups samples by LOCAL day: total, mean or the day's last reading.
Map<DateTime, double> aggregateByDay(List<NumericSample> samples, DayAgg agg) {
  final byDay = <DateTime, List<NumericSample>>{};
  for (final s in samples) {
    byDay.putIfAbsent(startOfDay(s.at.toLocal()), () => []).add(s);
  }
  return {
    for (final e in byDay.entries)
      e.key: switch (agg) {
        DayAgg.sum => e.value.fold(0.0, (t, s) => t + s.value),
        DayAgg.average =>
          e.value.fold(0.0, (t, s) => t + s.value) / e.value.length,
        DayAgg.last =>
          e.value.reduce((a, b) => b.at.isBefore(a.at) ? a : b).value,
      },
  };
}

/// A smart scale's readings for one local day (the day's last of each).
class BodyDay {
  const BodyDay({required this.day, this.weightKg, this.bodyFatPct});

  final DateTime day;
  final double? weightKg;
  final double? bodyFatPct;

  Map<String, dynamic> toJson() => {
    'day': formatDay(day),
    'weight_kg': _round(weightKg, 2),
    'body_fat_pct': _round(bodyFatPct, 1),
  };
}

/// Raw weighings -> one row per day. Body fat may arrive as a fraction (0.22,
/// HealthKit) or a percent (22, Health Connect): always sent as a percent.
List<BodyDay> dailyBody({
  required List<NumericSample> weightKg,
  required List<NumericSample> bodyFat,
}) {
  final w = aggregateByDay(weightKg, DayAgg.last);
  final f = aggregateByDay(bodyFat, DayAgg.last);
  final days = {...w.keys, ...f.keys}.toList()..sort();
  return [
    for (final d in days)
      BodyDay(
        day: d,
        weightKg: w[d],
        bodyFatPct: switch (f[d]) {
          null => null,
          final v when v <= 1 => v * 100,
          final v => v,
        },
      ),
  ];
}

class WorkoutRecord {
  const WorkoutRecord({
    required this.externalId,
    required this.name,
    required this.start,
    required this.end,
    this.distanceKm,
  });

  final String externalId;
  final String name;
  final DateTime start;
  final DateTime end;
  final double? distanceKm;

  Map<String, dynamic> toJson() => {
    'external_id': externalId,
    'name': name,
    'started_at': isoWithOffset(start),
    'ended_at': isoWithOffset(end),
    'distance_km': distanceKm == null
        ? null
        : double.parse(distanceKm!.toStringAsFixed(2)),
  };
}

/// One raw "asleep" sample. iOS gives many per night (core/deep/REM);
/// Health Connect gives one session per night.
class SleepSample {
  const SleepSample({required this.id, required this.start, required this.end});

  final String id;
  final DateTime start;
  final DateTime end;
}

class SleepSession {
  const SleepSession({
    required this.externalId,
    required this.start,
    required this.end,
    required this.hours,
  });

  final String externalId;
  final DateTime start;
  final DateTime end;

  /// Time asleep: the samples' total, without the awake gaps between them.
  final double hours;

  Map<String, dynamic> toJson() => {
    'external_id': externalId,
    'started_at': isoWithOffset(start),
    'ended_at': isoWithOffset(end),
    'hours': double.parse(hours.toStringAsFixed(2)),
  };
}

/// Samples closer than this belong to the same night.
const sleepGap = Duration(hours: 1);

/// Joins asleep samples into sessions. Overlaps (stages from two apps) aren't
/// double counted. The session id is its start time, so re-reading the same
/// night later (with more samples at the end) updates the same row.
List<SleepSession> mergeSleep(List<SleepSample> samples) {
  final sorted = [...samples.where((s) => s.end.isAfter(s.start))]
    ..sort((a, b) => a.start.compareTo(b.start));
  final out = <SleepSession>[];
  DateTime? start;
  DateTime? end;
  var asleep = Duration.zero;

  void flush() {
    if (start == null) return;
    out.add(
      SleepSession(
        externalId: 'sleep-${start.toUtc().millisecondsSinceEpoch}',
        start: start,
        end: end!,
        hours: asleep.inSeconds / 3600,
      ),
    );
  }

  for (final s in sorted) {
    if (end == null || s.start.difference(end) > sleepGap) {
      flush();
      start = s.start;
      end = s.end;
      asleep = s.end.difference(s.start);
      continue;
    }
    // Count only the part that doesn't overlap what we already have.
    if (s.end.isAfter(end)) {
      final from = s.start.isAfter(end) ? s.start : end;
      asleep += s.end.difference(from);
      end = s.end;
    }
  }
  flush();
  // A short nap is still sleep; ignore only fragments (< 15 min) that are noise.
  return [...out.where((s) => s.hours >= 0.25)];
}

/// "TRADITIONAL_STRENGTH_TRAINING" -> "Traditional strength training".
String workoutName(String activityType) {
  final words = activityType.toLowerCase().replaceAll('_', ' ').trim();
  if (words.isEmpty || words == 'other') return 'Workout';
  return words[0].toUpperCase() + words.substring(1);
}

/// Local midnight of [t]'s day.
DateTime startOfDay(DateTime t) => DateTime(t.year, t.month, t.day);

/// What to read: 7 days back on the first sync, else from the day before the
/// last sync (overlap is free: the API upserts).
({DateTime from, DateTime to}) syncWindow(DateTime now, DateTime? lastSync) {
  final firstDay = startOfDay(now).subtract(const Duration(days: 6));
  if (lastSync == null) return (from: firstDay, to: now);
  final from = startOfDay(lastSync).subtract(const Duration(days: 1));
  return (from: from.isBefore(firstDay) ? firstDay : from, to: now);
}

/// Every local midnight from [from]'s day to [to]'s day, inclusive.
List<DateTime> daysBetween(DateTime from, DateTime to) => [
  for (
    var d = startOfDay(from);
    !d.isAfter(to);
    d = DateTime(d.year, d.month, d.day + 1)
  )
    d,
];

String formatDay(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${_pad(d.month)}-${_pad(d.day)}';

/// ISO 8601 with the device's UTC offset ("2026-12-15T07:05:00+05:30"), which
/// the API needs to store UTC. Dart's toIso8601String() drops the offset.
String isoWithOffset(DateTime t) {
  final l = t.toLocal();
  final off = l.timeZoneOffset;
  final sign = off.isNegative ? '-' : '+';
  final m = off.inMinutes.abs();
  return '${formatDay(l)}T${_pad(l.hour)}:${_pad(l.minute)}:${_pad(l.second)}'
      '$sign${_pad(m ~/ 60)}:${_pad(m % 60)}';
}

String _pad(int n) => n.toString().padLeft(2, '0');

/// One vital reading for POST /health-sync/vitals (`VitalKind` in openapi.yaml):
/// spo2 %, resp_rate breaths/min, body_temp °C, bp mmHg, glucose mg/dL.
class VitalSample {
  const VitalSample({
    required this.externalId,
    required this.kind,
    required this.value,
    required this.at,
    this.value2,
  });

  final String externalId;
  final String kind;
  final double value;

  /// Diastolic, for bp only.
  final double? value2;
  final DateTime at;

  Map<String, dynamic> toJson() => {
    'external_id': externalId,
    'kind': kind,
    'value': _round(value, 1),
    'value2': _round(value2, 1),
    'measured_at': isoWithOffset(at),
  };
}

/// Watches sample SpO2 and breathing rate many times a day: send one average
/// per local day, keyed by kind and day so a later sync updates it.
List<VitalSample> dailyAverages(String kind, List<NumericSample> samples) {
  final byDay = aggregateByDay(samples, DayAgg.average);
  final days = byDay.keys.toList()..sort();
  return [
    for (final d in days)
      VitalSample(
        externalId: '$kind-${formatDay(d)}',
        kind: kind,
        // HealthKit reports SpO2 as a fraction (0.97).
        value: kind == 'spo2' && byDay[d]! <= 1 ? byDay[d]! * 100 : byDay[d]!,
        at: DateTime(d.year, d.month, d.day, 23, 59),
      ),
  ];
}

/// Blood pressure arrives as two series (systolic, diastolic) taken at the
/// same moment. Pairs them by time; a half without its other half is dropped.
List<VitalSample> pairBloodPressure(
  List<NumericSample> systolic,
  List<NumericSample> diastolic,
) {
  final dia = {for (final d in diastolic) d.at.millisecondsSinceEpoch: d.value};
  return [
    for (final s in systolic)
      if (dia[s.at.millisecondsSinceEpoch] case final d?)
        VitalSample(
          externalId: 'bp-${s.at.toUtc().millisecondsSinceEpoch}',
          kind: 'bp',
          value: s.value,
          value2: d,
          at: s.at,
        ),
  ];
}

/// Single readings (temperature, glucose), keyed by kind and time.
List<VitalSample> spotReadings(String kind, List<NumericSample> samples) => [
  for (final s in samples)
    VitalSample(
      externalId: '$kind-${s.at.toUtc().millisecondsSinceEpoch}',
      kind: kind,
      value: s.value,
      at: s.at,
    ),
];

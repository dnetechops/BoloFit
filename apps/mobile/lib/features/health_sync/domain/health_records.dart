/// What the phone reads from HealthKit / Health Connect, shaped for POST /health-sync/*.
/// Pure Dart: no plugin types here, so all of it is unit-tested.
library;

/// `healthkit` or `health_connect` (HealthSource in openapi.yaml).
typedef HealthSourceId = String;

/// Steps and active energy for one LOCAL calendar day.
class DailyMetric {
  const DailyMetric({required this.day, this.steps, this.activeKcal});

  /// Local midnight of the day.
  final DateTime day;
  final int? steps;
  final double? activeKcal;

  Map<String, dynamic> toJson() => {
    'day': formatDay(day),
    'steps': steps,
    'active_kcal': activeKcal == null
        ? null
        : double.parse(activeKcal!.toStringAsFixed(1)),
  };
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

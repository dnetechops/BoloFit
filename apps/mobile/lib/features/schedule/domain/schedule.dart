/// A recurring reminder (`Schedule` in openapi.yaml). [time] is local "HH:MM".
class Schedule {
  const Schedule({
    required this.id,
    required this.type,
    required this.label,
    required this.time,
    required this.days,
    required this.active,
  });

  factory Schedule.fromJson(Map<String, dynamic> j) => Schedule(
    id: j['id'] as int,
    type: j['type'] as String,
    label: j['label'] as String,
    time: j['time'] as String?,
    days: [for (final d in j['days'] as List) d as String],
    active: j['active'] as bool,
  );

  final int id;
  final String type;
  final String label;
  final String? time;
  final List<String> days;
  final bool active;

  /// Voice can create a schedule with no time; it can't fire until one is set.
  bool get canRemind => active && time != null && days.isNotEmpty;

  int get hour => int.parse(time!.substring(0, 2));
  int get minute => int.parse(time!.substring(3, 5));

  Schedule copyWith({bool? active}) => Schedule(
    id: id,
    type: type,
    label: label,
    time: time,
    days: days,
    active: active ?? this.active,
  );

  /// "07:30 · Mon Wed Fri", "13:00 · Every day", "No time set".
  String get summary {
    if (time == null || days.isEmpty) return 'No time set. Tap to set one.';
    return '$time · ${describeDays(days)}';
  }
}

const weekdays = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
const workdays = ['mon', 'tue', 'wed', 'thu', 'fri'];

/// "Every day", "Weekdays", "Weekends", "Mon Wed Fri".
String describeDays(List<String> days) {
  final set = days.toSet();
  if (set.length == 7) return 'Every day';
  if (set.length == 5 && set.containsAll(workdays)) return 'Weekdays';
  if (set.length == 2 && set.containsAll(['sat', 'sun'])) return 'Weekends';
  return [
    for (final d in weekdays)
      if (set.contains(d)) d[0].toUpperCase() + d.substring(1),
  ].join(' ');
}

const scheduleTypes = ['meal', 'gym', 'exercise', 'water', 'sleep', 'custom'];

String typeLabel(String type) => switch (type) {
  'meal' => 'Meal',
  'gym' => 'Gym',
  'exercise' => 'Exercise',
  'water' => 'Water',
  'sleep' => 'Sleep',
  _ => 'Other',
};

/// Body for POST /schedules and PATCH /schedules/{id}.
class ScheduleInput {
  const ScheduleInput({
    required this.type,
    required this.label,
    required this.time,
    required this.days,
  });

  final String type;
  final String label;
  final String time;
  final List<String> days;

  Map<String, dynamic> toJson() => {
    'type': type,
    'label': label.trim(),
    'time': time,
    'days': [
      for (final d in weekdays)
        if (days.contains(d)) d,
    ],
  };
}

String? validateScheduleLabel(String? v) {
  final t = v?.trim() ?? '';
  if (t.isEmpty) return 'Give it a name';
  if (t.length > 50) return 'At most 50 characters';
  return null;
}

/// "HH:MM" from hour and minute.
String formatTime(int hour, int minute) =>
    '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

/// Same order as GET /schedules: active first, then by time (unset last), then id.
List<Schedule> sortSchedules(Iterable<Schedule> list) =>
    [...list]..sort((a, b) {
      if (a.active != b.active) return a.active ? -1 : 1;
      final t = (a.time ?? '99:99').compareTo(b.time ?? '99:99');
      return t != 0 ? t : a.id.compareTo(b.id);
    });

/// Sensible first time to show in the editor for a new reminder of [type].
(int, int) defaultTimeFor(String type) => switch (type) {
  'meal' => (13, 0),
  'gym' || 'exercise' => (7, 0),
  'water' => (10, 0),
  'sleep' => (22, 30),
  _ => (9, 0),
};

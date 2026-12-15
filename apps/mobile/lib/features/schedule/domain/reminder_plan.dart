import 'schedule.dart';

/// One OS-level notification to schedule. [weekday] is 1 (Mon)..7 (Sun),
/// or null for "every day at this time" (one notification instead of seven).
class PlannedReminder {
  const PlannedReminder({
    required this.id,
    required this.scheduleId,
    required this.weekday,
    required this.hour,
    required this.minute,
    required this.title,
    required this.body,
  });

  final int id;
  final int scheduleId;
  final int? weekday;
  final int hour;
  final int minute;
  final String title;
  final String body;

  /// Where a tap on the notification goes.
  static const route = '/log';

  @override
  bool operator ==(Object other) =>
      other is PlannedReminder &&
      other.id == id &&
      other.weekday == weekday &&
      other.hour == hour &&
      other.minute == minute &&
      other.title == title &&
      other.body == body;

  @override
  int get hashCode => Object.hash(id, weekday, hour, minute, title, body);

  @override
  String toString() =>
      'PlannedReminder($id, day $weekday, $hour:$minute, $title)';
}

/// iOS keeps at most 64 pending local notifications per app. Leave headroom.
const maxPendingReminders = 60;

/// Result of [planReminders]: what to schedule, and how many were left out.
class ReminderPlan {
  const ReminderPlan(this.reminders, {this.dropped = 0});

  final List<PlannedReminder> reminders;
  final int dropped;
}

/// Turns schedules into notifications. Pure: unit-tested, no plugin.
/// Ids are stable per (schedule, weekday): scheduleId * 10 + weekday (0 = daily).
ReminderPlan planReminders(List<Schedule> schedules) {
  final out = <PlannedReminder>[];
  var dropped = 0;
  final ordered = [...schedules.where((s) => s.canRemind)]
    ..sort((a, b) => a.id.compareTo(b.id));

  for (final s in ordered) {
    final (title, body) = reminderText(s);
    final days = s.days.toSet();
    final slots = days.length == 7
        ? const <int?>[null]
        : [
            for (var i = 0; i < 7; i++)
              if (days.contains(weekdays[i])) i + 1,
          ];

    if (out.length + slots.length > maxPendingReminders) {
      dropped += slots.length;
      continue;
    }
    for (final day in slots) {
      out.add(
        PlannedReminder(
          id: s.id * 10 + (day ?? 0),
          scheduleId: s.id,
          weekday: day,
          hour: s.hour,
          minute: s.minute,
          title: title,
          body: body,
        ),
      );
    }
  }
  return ReminderPlan(out, dropped: dropped);
}

/// Notification title and body by schedule type.
(String, String) reminderText(Schedule s) => switch (s.type) {
  'meal' => ('${s.label} time', 'Tap to log what you ate.'),
  'gym' ||
  'exercise' => ('${s.label} time', 'Log your workout when you are done.'),
  'water' => ('Time for some water', 'Tap to log a glass.'),
  'sleep' => ('${s.label}: wind down', 'Tap to log your sleep.'),
  _ => (s.label, 'Tap to log it.'),
};

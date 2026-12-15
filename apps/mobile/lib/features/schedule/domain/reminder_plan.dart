import 'schedule.dart';

/// One OS-level notification to schedule. [weekday] is 1 (Mon)..7 (Sun),
/// or null for "every day at this time" (one notification instead of seven).
///
/// Repeating reminders start on [startDay] (local date) or later. A [once]
/// reminder fires a single time, on [startDay]: that is how today's reminder
/// is skipped when the user has already logged it (smart reminders).
class PlannedReminder {
  const PlannedReminder({
    required this.id,
    required this.scheduleId,
    required this.weekday,
    required this.hour,
    required this.minute,
    required this.title,
    required this.body,
    this.once = false,
    this.startDay,
  });

  final int id;
  final int scheduleId;
  final int? weekday;
  final int hour;
  final int minute;
  final String title;
  final String body;
  final bool once;

  /// Local calendar date (time ignored).
  final DateTime? startDay;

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
      other.body == body &&
      other.once == once &&
      other.startDay == startDay;

  @override
  int get hashCode =>
      Object.hash(id, weekday, hour, minute, title, body, once, startDay);

  @override
  String toString() =>
      'PlannedReminder($id, day $weekday, $hour:$minute, $title'
      '${once ? ', once' : ''}${startDay == null ? '' : ', from $startDay'})';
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
/// Ids are stable per (schedule, weekday): scheduleId * 10 + weekday (0 = daily),
/// and scheduleId * 10 + 8 for today's one-off.
///
/// With [now] (smart reminders): repeating reminders start tomorrow, and
/// today's still-upcoming reminder is a one-off, left out when its schedule is
/// in [doneToday]. If the app isn't opened, tomorrow's reminders still fire.
ReminderPlan planReminders(
  List<Schedule> schedules, {
  DateTime? now,
  Set<int> doneToday = const {},
}) {
  final today = now == null ? null : DateTime(now.year, now.month, now.day);
  final tomorrow = today == null
      ? null
      : DateTime(today.year, today.month, today.day + 1);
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

    final fireToday =
        now != null &&
        !doneToday.contains(s.id) &&
        slots.any((d) => d == null || d == now.weekday) &&
        DateTime(now.year, now.month, now.day, s.hour, s.minute).isAfter(now);
    final count = slots.length + (fireToday ? 1 : 0);

    if (out.length + count > maxPendingReminders) {
      dropped += count;
      continue;
    }
    if (fireToday) {
      out.add(
        PlannedReminder(
          id: s.id * 10 + 8,
          scheduleId: s.id,
          weekday: now.weekday,
          hour: s.hour,
          minute: s.minute,
          title: title,
          body: body,
          once: true,
          startDay: today,
        ),
      );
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
          startDay: tomorrow,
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

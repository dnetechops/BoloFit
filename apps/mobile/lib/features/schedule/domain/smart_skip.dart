import '../../dashboard/domain/dashboard.dart';
import 'schedule.dart';

/// Smart reminders: why today's reminder for [s] isn't needed, or null.
/// Pure: decided from today's dashboard on the phone, no server push.
///
/// - meal: a meal is already logged in the matching slot (from the label,
///   else from the reminder time).
/// - gym / exercise: a workout is logged (synced ones count from 10 minutes,
///   so a short walk the watch picked up doesn't silence a gym reminder).
/// - water: the daily goal is reached, or water was logged in the hour before.
/// - sleep and custom reminders always fire.
String? skipReason(Schedule s, Dashboard today, DateTime now) {
  if (!s.canRemind || today.date != _ymd(now)) return null;
  if (!s.days.contains(weekdays[now.weekday - 1])) return null;
  final at = DateTime(now.year, now.month, now.day, s.hour, s.minute);
  switch (s.type) {
    case 'meal':
      final slot = mealSlotFor(s);
      final logged = today.mealSlots.any(
        (m) => m.slot == slot && m.meals.isNotEmpty,
      );
      return logged ? '${_cap(slot)} logged' : null;
    case 'gym' || 'exercise':
      final done = today.exercises.any(
        (e) => !e.synced || (e.durationMin ?? 0) >= 10,
      );
      return done ? 'Workout logged' : null;
    case 'water':
      if (today.waterGoalMl > 0 && today.waterMl >= today.waterGoalMl) {
        return 'Water goal reached';
      }
      final recent = today.water.any(
        (w) =>
            !w.at.isAfter(at) &&
            w.at.isAfter(at.subtract(const Duration(hours: 1))),
      );
      return recent ? 'Water logged in the last hour' : null;
    default:
      return null;
  }
}

/// Schedule ids whose reminder today can be skipped.
Set<int> doneToday(List<Schedule> schedules, Dashboard? today, DateTime now) =>
    today == null
    ? const {}
    : {
        for (final s in schedules)
          if (skipReason(s, today, now) != null) s.id,
      };

/// breakfast | lunch | snack | dinner, from the label, else the time.
String mealSlotFor(Schedule s) {
  final l = s.label.toLowerCase();
  if (RegExp(r'breakfast|nashta|nasta|morning').hasMatch(l)) return 'breakfast';
  if (RegExp(r'lunch').hasMatch(l)) return 'lunch';
  if (RegExp(r'dinner|supper').hasMatch(l)) return 'dinner';
  if (RegExp(r'snack|tea|chai|evening').hasMatch(l)) return 'snack';
  final m = s.hour * 60 + s.minute;
  if (m < 11 * 60) return 'breakfast';
  if (m < 15 * 60 + 30) return 'lunch';
  if (m < 18 * 60 + 30) return 'snack';
  return 'dinner';
}

String _cap(String s) => s[0].toUpperCase() + s.substring(1);

String _ymd(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

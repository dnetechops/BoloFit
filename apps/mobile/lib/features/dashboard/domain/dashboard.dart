import 'day_summary.dart';
import 'nutrients.dart';

/// GET /dashboard/today (`Dashboard` in openapi.yaml).
class Dashboard {
  const Dashboard({
    required this.date,
    required this.steps,
    required this.stepGoal,
    required this.activeKcal,
    required this.kcalIn,
    required this.kcalIncomplete,
    required this.waterMl,
    required this.waterGoalMl,
    required this.sleep,
    required this.mealSlots,
    required this.exercises,
    required this.nextReminder,
    required this.healthSyncedAt,
    this.water = const [],
    this.nutrients = const [],
    this.macros = const [],
    this.heart = const HeartActivity(),
    this.kcalGoal,
  });

  factory Dashboard.fromJson(Map<String, dynamic> j) {
    final sleep = j['sleep'] as Map<String, dynamic>?;
    final next = j['next_reminder'] as Map<String, dynamic>?;
    return Dashboard(
      date: j['date'] as String,
      steps: (j['steps'] as num?)?.toInt(),
      stepGoal: (j['step_goal'] as num).toInt(),
      kcalGoal: (j['kcal_goal'] as num?)?.toInt(),
      activeKcal: (j['active_kcal'] as num?)?.toDouble(),
      kcalIn: (j['kcal_in'] as num).toDouble(),
      kcalIncomplete: j['kcal_incomplete'] as bool,
      waterMl: (j['water_ml'] as num).toInt(),
      waterGoalMl: (j['water_goal_ml'] as num).toInt(),
      sleep: sleep == null ? null : LastNight.fromJson(sleep),
      mealSlots: [
        for (final s in j['meals_by_slot'] as List)
          MealSlot.fromJson(s as Map<String, dynamic>),
      ],
      exercises: [
        for (final e in j['exercises'] as List)
          LoggedExercise.fromJson(e as Map<String, dynamic>),
      ],
      nextReminder: next == null ? null : NextReminder.fromJson(next),
      healthSyncedAt: _time(j['health_synced_at']),
      water: [
        for (final w in j['water'] as List? ?? const [])
          LoggedWater.fromJson(w as Map<String, dynamic>),
      ],
      nutrients: nutrientTotals(j['nutrients']),
      macros: nutrientTotals(j['macros']),
      heart: HeartActivity.fromJson(j),
    );
  }

  final String date;
  final int? steps;
  final int stepGoal;

  /// The user's calorie goal (their own or the estimate); null when unknown.
  final int? kcalGoal;
  final double? activeKcal;
  final double kcalIn;
  final bool kcalIncomplete;
  final int waterMl;
  final int waterGoalMl;
  final LastNight? sleep;
  final List<MealSlot> mealSlots;
  final List<LoggedExercise> exercises;
  final NextReminder? nextReminder;
  final DateTime? healthSyncedAt;

  /// Today's water entries (each can be edited or deleted).
  final List<LoggedWater> water;

  /// Vitamins and minerals in today's meals.
  final List<NutrientTotal> nutrients;

  /// Protein, carbs and fat in grams (M32, `MacroTotals`); same rules as [nutrients].
  final List<NutrientTotal> macros;

  /// Distance, floors and heart numbers the phone or watch recorded.
  final HeartActivity heart;

  /// Nothing the user logged themselves today (synced steps, sleep and
  /// workouts don't count): nudge them to the mic.
  bool get nothingLogged =>
      mealSlots.isEmpty &&
      exercises.every((e) => e.synced) &&
      waterMl == 0 &&
      (sleep == null || sleep!.source != 'manual');
}

class LastNight {
  const LastNight({
    required this.hours,
    required this.start,
    required this.end,
    required this.source,
    this.id,
  });

  factory LastNight.fromJson(Map<String, dynamic> j) => LastNight(
    id: j['id'] as int?,
    hours: (j['hours'] as num).toDouble(),
    start: j['started_at'] == null
        ? null
        : _wallClock(j['started_at'] as String),
    end: _wallClock(j['ended_at'] as String),
    source: j['source'] as String,
  );

  final double hours;

  /// Wall-clock times in the user's timezone.
  final DateTime? start;
  final DateTime end;
  final String source;

  /// The sleep entry to edit; null when synced (read-only) or summed.
  final int? id;
}

class LoggedWater {
  const LoggedWater({required this.id, required this.ml, required this.at});

  factory LoggedWater.fromJson(Map<String, dynamic> j) => LoggedWater(
    id: j['id'] as int,
    ml: (j['ml'] as num).toInt(),
    at: _wallClock(j['logged_at'] as String),
  );

  final int id;
  final int ml;

  /// Wall-clock time in the user's timezone.
  final DateTime at;
}

class MealSlot {
  const MealSlot({
    required this.slot,
    required this.kcal,
    required this.kcalIncomplete,
    required this.meals,
  });

  factory MealSlot.fromJson(Map<String, dynamic> j) => MealSlot(
    slot: j['slot'] as String,
    kcal: (j['kcal_total'] as num).toDouble(),
    kcalIncomplete: j['kcal_incomplete'] as bool,
    meals: [
      for (final m in j['meals'] as List)
        LoggedMeal.fromJson(m as Map<String, dynamic>),
    ],
  );

  final String slot;
  final double kcal;
  final bool kcalIncomplete;
  final List<LoggedMeal> meals;

  String get title => slot[0].toUpperCase() + slot.substring(1);
}

class NextReminder {
  const NextReminder({
    required this.label,
    required this.type,
    required this.at,
  });

  factory NextReminder.fromJson(Map<String, dynamic> j) => NextReminder(
    label: j['label'] as String,
    type: j['type'] as String,
    at: _wallClock(j['at'] as String),
  );

  final String label;
  final String type;

  /// Wall-clock time in the user's timezone (offset ignored on purpose).
  final DateTime at;
}

DateTime? _time(Object? v) => v == null ? null : DateTime.parse(v as String);

/// "2026-12-15T20:30:00+05:30" -> 20:30 as shown to the user, whatever the
/// phone's zone. The API already put it in the user's timezone.
DateTime _wallClock(String iso) => DateTime.parse(iso.substring(0, 19));

/// 0..1 for progress bars.
double progress(num value, num goal) =>
    goal <= 0 ? 0 : (value / goal).clamp(0, 1).toDouble();

/// 8123 -> "8,123".
String formatThousands(int n) {
  final s = n.abs().toString();
  final b = StringBuffer(n < 0 ? '-' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}

/// 6.75 -> "6h 45m".
String formatHours(double h) {
  final mins = (h * 60).round();
  return mins % 60 == 0 ? '${mins ~/ 60}h' : '${mins ~/ 60}h ${mins % 60}m';
}

/// "07:05".
String hhmm(DateTime t) {
  final l = t.isUtc ? t.toLocal() : t;
  return '${l.hour.toString().padLeft(2, '0')}:${l.minute.toString().padLeft(2, '0')}';
}

/// "20:30" today, "Tomorrow 07:00", "Fri 07:00".
String whenLabel(DateTime now, DateTime at) {
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(at.year, at.month, at.day);
  final diff = day.difference(today).inDays;
  if (diff <= 0) return hhmm(at);
  if (diff == 1) return 'Tomorrow ${hhmm(at)}';
  const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  return '${names[at.weekday - 1]} ${hhmm(at)}';
}

/// "just now", "5 min ago", "2 h ago", "yesterday".
String ago(DateTime now, DateTime then) {
  final d = now.difference(then);
  if (d.inMinutes < 1) return 'just now';
  if (d.inMinutes < 60) return '${d.inMinutes} min ago';
  if (d.inHours < 24) return '${d.inHours} h ago';
  return d.inDays == 1 ? 'yesterday' : '${d.inDays} days ago';
}

/// Today's distance, floors and heart numbers from Health (all optional).
/// Raw values only: no ranges or advice (not a medical device).
class HeartActivity {
  const HeartActivity({
    this.distanceKm,
    this.floors,
    this.restingHr,
    this.avgHr,
    this.hrvMs,
    this.hrvMethod,
  });

  factory HeartActivity.fromJson(Map<String, dynamic> j) => HeartActivity(
    distanceKm: (j['distance_km'] as num?)?.toDouble(),
    floors: (j['floors'] as num?)?.toInt(),
    restingHr: (j['resting_hr'] as num?)?.toInt(),
    avgHr: (j['avg_hr'] as num?)?.toInt(),
    hrvMs: (j['hrv_ms'] as num?)?.toDouble(),
    hrvMethod: j['hrv_method'] as String?,
  );

  final double? distanceKm;
  final int? floors;
  final int? restingHr;
  final int? avgHr;
  final double? hrvMs;

  /// `sdnn` (Apple Health) or `rmssd` (Health Connect).
  final String? hrvMethod;

  bool get isEmpty =>
      distanceKm == null &&
      floors == null &&
      restingHr == null &&
      avgHr == null &&
      hrvMs == null;
}

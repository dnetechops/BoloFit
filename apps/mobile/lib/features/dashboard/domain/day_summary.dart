import 'dashboard.dart';
import 'nutrients.dart';

/// One local day of confirmed entries (`Day` in openapi.yaml).
class DaySummary {
  const DaySummary({
    required this.date,
    required this.kcalIn,
    required this.kcalIncomplete,
    required this.waterMl,
    required this.waterGoalMl,
    required this.exerciseMin,
    required this.sleepHours,
    required this.meals,
    required this.exercises,
    this.water = const [],
    this.sleep = const [],
    this.nutrients = const [],
    this.macros = const [],
  });

  factory DaySummary.fromJson(Map<String, dynamic> json) {
    final t = json['totals'] as Map<String, dynamic>;
    return DaySummary(
      date: json['date'] as String,
      kcalIn: (t['kcal_in'] as num).toDouble(),
      kcalIncomplete: t['kcal_incomplete'] as bool,
      waterMl: (t['water_ml'] as num).toInt(),
      waterGoalMl: (t['water_goal_ml'] as num).toInt(),
      exerciseMin: (t['exercise_min'] as num).toDouble(),
      sleepHours: (t['sleep_hours'] as num).toDouble(),
      meals: [
        for (final m in json['meals'] as List)
          LoggedMeal.fromJson(m as Map<String, dynamic>),
      ],
      exercises: [
        for (final e in json['exercises'] as List)
          LoggedExercise.fromJson(e as Map<String, dynamic>),
      ],
      water: [
        for (final w in json['water'] as List? ?? const [])
          LoggedWater.fromJson(w as Map<String, dynamic>),
      ],
      sleep: [
        for (final s in json['sleep'] as List? ?? const [])
          LoggedSleep.fromJson(s as Map<String, dynamic>),
      ],
      nutrients: nutrientTotals(json['nutrients']),
      macros: nutrientTotals(json['macros']),
    );
  }

  final String date;
  final double kcalIn;
  final bool kcalIncomplete;
  final int waterMl;
  final int waterGoalMl;
  final double exerciseMin;
  final double sleepHours;
  final List<LoggedMeal> meals;
  final List<LoggedExercise> exercises;
  final List<LoggedWater> water;
  final List<LoggedSleep> sleep;
  final List<NutrientTotal> nutrients;

  /// Protein, carbs and fat in grams (M32, `MacroTotals`); same rules as [nutrients].
  final List<NutrientTotal> macros;

  bool get isEmpty =>
      meals.isEmpty && exercises.isEmpty && waterMl == 0 && sleepHours == 0;
}

/// One saved night. Synced ones are read-only.
class LoggedSleep {
  const LoggedSleep({
    required this.id,
    required this.hours,
    this.source = 'manual',
  });

  factory LoggedSleep.fromJson(Map<String, dynamic> j) => LoggedSleep(
    id: j['id'] as int,
    hours: (j['hours'] as num).toDouble(),
    source: j['source'] as String? ?? 'manual',
  );

  final int id;
  final double hours;
  final String source;

  bool get synced => source == 'healthkit' || source == 'health_connect';
}

class LoggedMeal {
  const LoggedMeal({
    required this.id,
    required this.slot,
    required this.kcal,
    required this.kcalIncomplete,
    required this.items,
    this.foods = const [],
  });

  factory LoggedMeal.fromJson(Map<String, dynamic> j) {
    final foods = [
      for (final i in j['items'] as List)
        FoodLine(
          name: (i as Map<String, dynamic>)['name'] as String,
          qty: (i['qty'] as num?)?.toDouble(),
          unit: i['unit'] as String?,
          kcal: (i['kcal'] as num?)?.toDouble(),
          own: i['kcal_source'] == 'own',
        ),
    ];
    return LoggedMeal(
      id: j['id'] as int,
      slot: j['meal_slot'] as String,
      kcal: (j['kcal_total'] as num?)?.toDouble(),
      kcalIncomplete: j['kcal_incomplete'] as bool,
      items: [for (final f in foods) formatFoodItem(f.name, f.qty, f.unit)],
      foods: foods,
    );
  }

  final int id;
  final String slot;
  final double? kcal;
  final bool kcalIncomplete;

  /// Display strings, e.g. "2 piece roti".
  final List<String> items;

  /// The same items as data, for the edit sheet.
  final List<FoodLine> foods;
}

/// One food in a saved meal.
class FoodLine {
  const FoodLine({
    required this.name,
    this.qty,
    this.unit,
    this.kcal,
    this.own = false,
  });

  final String name;
  final double? qty;
  final String? unit;

  /// Null = unknown (never guessed).
  final double? kcal;

  /// The calories are the user's own number (My foods, M26).
  final bool own;
}

class LoggedExercise {
  const LoggedExercise({
    required this.id,
    required this.name,
    required this.detail,
    this.source = 'manual',
    this.durationMin,
    this.distanceKm,
    this.matchedTo,
  });

  factory LoggedExercise.fromJson(Map<String, dynamic> j) {
    String? n(String k, String suffix) {
      final v = (j[k] as num?)?.toDouble();
      return v == null ? null : '${formatNumber(v)}$suffix';
    }

    final sets = j['sets'] as int?;
    final reps = j['reps'] as int?;
    return LoggedExercise(
      id: j['id'] as int,
      name: j['name'] as String,
      source: j['source'] as String? ?? 'manual',
      durationMin: (j['duration_min'] as num?)?.toDouble(),
      distanceKm: (j['distance_km'] as num?)?.toDouble(),
      matchedTo: j['matched_to'] as int?,
      detail: [
        if (sets != null && reps != null)
          '$sets×$reps'
        else if (sets != null)
          '$sets sets'
        else if (reps != null)
          '$reps reps',
        ?n('weight_kg', ' kg'),
        ?n('duration_min', ' min'),
        ?n('distance_km', ' km'),
      ].join(' · '),
    );
  }

  final int id;
  final String name;
  final String detail;

  /// manual | voice | healthkit | health_connect
  final String source;

  final double? durationMin;
  final double? distanceKm;

  /// The synced workout this entry duplicates (the API leaves it out of
  /// exercise totals). Null when it counts on its own.
  final int? matchedTo;

  bool get synced => source == 'healthkit' || source == 'health_connect';

  /// Detail line, with a note when the phone recorded the same workout.
  String get subtitle => [
    if (detail.isNotEmpty) detail,
    if (matchedTo != null) matchedNote,
  ].join(' · ');
}

/// Shown on a logged workout the phone also recorded.
const matchedNote = 'Also synced from your phone, counted once';

/// 2.0 -> "2", 2.5 -> "2.5".
String formatNumber(double v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

/// "2 piece roti", "dal".
String formatFoodItem(String name, double? qty, String? unit) =>
    [if (qty != null) formatNumber(qty), ?unit, name].join(' ');

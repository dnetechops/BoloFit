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

  bool get isEmpty =>
      meals.isEmpty && exercises.isEmpty && waterMl == 0 && sleepHours == 0;
}

class LoggedMeal {
  const LoggedMeal({
    required this.id,
    required this.slot,
    required this.kcal,
    required this.kcalIncomplete,
    required this.items,
  });

  factory LoggedMeal.fromJson(Map<String, dynamic> j) => LoggedMeal(
    id: j['id'] as int,
    slot: j['meal_slot'] as String,
    kcal: (j['kcal_total'] as num?)?.toDouble(),
    kcalIncomplete: j['kcal_incomplete'] as bool,
    items: [
      for (final i in j['items'] as List)
        formatFoodItem(
          (i as Map<String, dynamic>)['name'] as String,
          (i['qty'] as num?)?.toDouble(),
          i['unit'] as String?,
        ),
    ],
  );

  final int id;
  final String slot;
  final double? kcal;
  final bool kcalIncomplete;

  /// Display strings, e.g. "2 piece roti".
  final List<String> items;
}

class LoggedExercise {
  const LoggedExercise({
    required this.id,
    required this.name,
    required this.detail,
    this.source = 'manual',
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

  bool get synced => source == 'healthkit' || source == 'health_connect';
}

/// 2.0 -> "2", 2.5 -> "2.5".
String formatNumber(double v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

/// "2 piece roti", "dal".
String formatFoodItem(String name, double? qty, String? unit) =>
    [if (qty != null) formatNumber(qty), ?unit, name].join(' ');

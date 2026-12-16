import '../../dashboard/domain/nutrients.dart';

/// Daily totals for one Monday-Sunday week (`Week` in openapi.yaml).
class Week {
  const Week({
    required this.start,
    required this.end,
    required this.isCurrent,
    required this.waterGoalMl,
    required this.stepGoal,
    required this.days,
    required this.averages,
    this.nutrients = const [],
  });

  factory Week.fromJson(Map<String, dynamic> j) {
    final a = j['averages'] as Map<String, dynamic>;
    double? n(String k) => (a[k] as num?)?.toDouble();
    return Week(
      start: j['start'] as String,
      end: j['end'] as String,
      isCurrent: j['is_current'] as bool,
      waterGoalMl: (j['water_goal_ml'] as num).toInt(),
      stepGoal: (j['step_goal'] as num).toInt(),
      days: [
        for (final d in j['days'] as List)
          WeekDay.fromJson(d as Map<String, dynamic>),
      ],
      averages: WeekAverages(
        kcalIn: n('kcal_in'),
        waterMl: n('water_ml'),
        steps: n('steps'),
        sleepHours: n('sleep_hours'),
        exerciseMin: n('exercise_min'),
        distanceKm: n('distance_km'),
        restingHr: n('resting_hr'),
      ),
      nutrients: nutrientAverages(j['nutrient_averages']),
    );
  }

  /// YYYY-MM-DD, a Monday.
  final String start;
  final String end;
  final bool isCurrent;
  final int waterGoalMl;
  final int stepGoal;
  final List<WeekDay> days;
  final WeekAverages averages;

  /// Vitamins and minerals, average per day with meals.
  final List<NutrientAverage> nutrients;

  /// Tallest kcal bar, so the chart scales to the week.
  double get maxKcal =>
      days.fold(0, (m, d) => d.kcalIn > m ? d.kcalIn.toDouble() : m);

  bool get isEmpty => days.every((d) => !d.hasData);
}

class WeekDay {
  const WeekDay({
    required this.date,
    required this.future,
    required this.kcalIn,
    required this.kcalIncomplete,
    required this.meals,
    required this.waterMl,
    required this.exerciseMin,
    this.sleepHours,
    this.steps,
    this.activeKcal,
    this.distanceKm,
    this.restingHr,
  });

  factory WeekDay.fromJson(Map<String, dynamic> j) => WeekDay(
    date: j['date'] as String,
    future: j['future'] as bool,
    kcalIn: (j['kcal_in'] as num).toInt(),
    kcalIncomplete: j['kcal_incomplete'] as bool,
    meals: (j['meals'] as num).toInt(),
    waterMl: (j['water_ml'] as num).toInt(),
    exerciseMin: (j['exercise_min'] as num).round(),
    sleepHours: (j['sleep_hours'] as num?)?.toDouble(),
    steps: (j['steps'] as num?)?.toInt(),
    activeKcal: (j['active_kcal'] as num?)?.toInt(),
    distanceKm: (j['distance_km'] as num?)?.toDouble(),
    restingHr: (j['resting_hr'] as num?)?.toInt(),
  );

  final String date;
  final bool future;
  final int kcalIn;
  final bool kcalIncomplete;
  final int meals;
  final int waterMl;
  final int exerciseMin;
  final double? sleepHours;
  final int? steps;
  final int? activeKcal;
  final double? distanceKm;
  final int? restingHr;

  bool get hasData =>
      meals > 0 ||
      waterMl > 0 ||
      exerciseMin > 0 ||
      sleepHours != null ||
      steps != null;
}

class WeekAverages {
  const WeekAverages({
    this.kcalIn,
    this.waterMl,
    this.steps,
    this.sleepHours,
    this.exerciseMin,
    this.distanceKm,
    this.restingHr,
  });

  final double? kcalIn;
  final double? waterMl;
  final double? steps;
  final double? sleepHours;
  final double? exerciseMin;
  final double? distanceKm;
  final double? restingHr;
}

const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

DateTime _parse(String ymd) => DateTime.utc(
  int.parse(ymd.substring(0, 4)),
  int.parse(ymd.substring(5, 7)),
  int.parse(ymd.substring(8, 10)),
);

String _ymd(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// "2026-12-14" -> "Mon".
String weekdayShort(String ymd) => _days[_parse(ymd).weekday - 1];

/// "2026-12-14" -> "Mon 14 Dec".
String dayTitle(String ymd) {
  final d = _parse(ymd);
  return '${_days[d.weekday - 1]} ${d.day} ${_months[d.month - 1]}';
}

/// "14–20 Dec", or "28 Dec – 3 Jan" across months.
String weekRange(String start, String end) {
  final s = _parse(start);
  final e = _parse(end);
  return s.month == e.month
      ? '${s.day}–${e.day} ${_months[e.month - 1]}'
      : '${s.day} ${_months[s.month - 1]} – ${e.day} ${_months[e.month - 1]}';
}

/// The date [weeks] weeks from [ymd] (negative = back).
String shiftWeeks(String ymd, int weeks) =>
    _ymd(_parse(ymd).add(Duration(days: 7 * weeks)));

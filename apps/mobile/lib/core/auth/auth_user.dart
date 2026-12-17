/// The signed-in user as returned by `/me` (schema `User` in openapi.yaml).
class AuthUser {
  const AuthUser({
    required this.id,
    required this.name,
    required this.email,
    required this.timezone,
    this.heightCm,
    this.weightKg,
    this.dateOfBirth,
    this.sex,
    this.dailyWaterGoalMl = 2500,
    this.dailyStepGoal = 8000,
    this.dailyKcalGoal,
    this.activityLevel,
    this.kcalTarget,
  });

  factory AuthUser.fromJson(Map<String, dynamic> json) => AuthUser(
    id: json['id'] as int,
    name: json['name'] as String,
    email: json['email'] as String,
    timezone: json['timezone'] as String,
    heightCm: (json['height_cm'] as num?)?.toDouble(),
    weightKg: (json['weight_kg'] as num?)?.toDouble(),
    dateOfBirth: json['date_of_birth'] == null
        ? null
        : DateTime.parse(json['date_of_birth'] as String),
    sex: json['sex'] as String?,
    dailyWaterGoalMl: json['daily_water_goal_ml'] as int? ?? 2500,
    dailyStepGoal: json['daily_step_goal'] as int? ?? 8000,
    dailyKcalGoal: json['daily_kcal_goal'] as int?,
    activityLevel: json['activity_level'] as String?,
    kcalTarget: json['kcal_target'] == null
        ? null
        : KcalTarget.fromJson(json['kcal_target'] as Map<String, dynamic>),
  );

  final int id;
  final String name;
  final String email;
  final String timezone;
  final double? heightCm;
  final double? weightKg;
  final DateTime? dateOfBirth;
  final String? sex;
  final int dailyWaterGoalMl;
  final int dailyStepGoal;

  /// The user's own calorie goal; null = use the estimate.
  final int? dailyKcalGoal;
  final String? activityLevel;
  final KcalTarget? kcalTarget;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'timezone': timezone,
    'height_cm': heightCm,
    'weight_kg': weightKg,
    'date_of_birth': dateOfBirth == null ? null : formatDate(dateOfBirth!),
    'sex': sex,
    'daily_water_goal_ml': dailyWaterGoalMl,
    'daily_step_goal': dailyStepGoal,
    'daily_kcal_goal': dailyKcalGoal,
    'activity_level': activityLevel,
    'kcal_target': kcalTarget?.toJson(),
  };

  /// API date format: YYYY-MM-DD.
  static String formatDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

/// Daily calorie goal (`KcalTarget`): the user's own number, else the API's
/// estimate of what they burn in a day. Maintenance only, never advice.
class KcalTarget {
  const KcalTarget({
    required this.value,
    required this.custom,
    required this.suggested,
    required this.activityLevel,
    this.missing = const [],
  });

  factory KcalTarget.fromJson(Map<String, dynamic> j) => KcalTarget(
    value: j['value'] as int?,
    custom: j['custom'] as bool? ?? false,
    suggested: j['suggested'] as int?,
    activityLevel: j['activity_level'] as String? ?? 'sedentary',
    missing: [for (final m in j['missing'] as List? ?? const []) m as String],
  );

  final int? value;
  final bool custom;
  final int? suggested;
  final String activityLevel;

  /// Why there is no estimate: weight_kg, height_cm, date_of_birth, adult.
  final List<String> missing;

  Map<String, dynamic> toJson() => {
    'value': value,
    'custom': custom,
    'suggested': suggested,
    'activity_level': activityLevel,
    'missing': missing,
  };
}

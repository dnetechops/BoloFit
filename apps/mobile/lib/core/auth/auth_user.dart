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
  };

  /// API date format: YYYY-MM-DD.
  static String formatDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

import '../../../core/auth/auth_user.dart';

/// Body of `PATCH /me`. The form always sends every field; nulls clear optional ones.
class ProfileUpdate {
  const ProfileUpdate({
    required this.name,
    required this.timezone,
    required this.heightCm,
    required this.weightKg,
    required this.dateOfBirth,
    required this.sex,
    required this.dailyWaterGoalMl,
    required this.dailyStepGoal,
  });

  final String name;
  final String timezone;
  final double? heightCm;
  final double? weightKg;
  final DateTime? dateOfBirth;
  final String? sex;
  final int dailyWaterGoalMl;
  final int dailyStepGoal;

  Map<String, dynamic> toJson() => {
    'name': name.trim(),
    'timezone': timezone,
    'height_cm': heightCm,
    'weight_kg': weightKg,
    'date_of_birth': dateOfBirth == null
        ? null
        : AuthUser.formatDate(dateOfBirth!),
    'sex': sex,
    'daily_water_goal_ml': dailyWaterGoalMl,
    'daily_step_goal': dailyStepGoal,
  };
}

/// Choices for `sex` (null = prefer not to say).
const sexOptions = <String?, String>{
  null: 'Prefer not to say',
  'female': 'Female',
  'male': 'Male',
  'other': 'Other',
};

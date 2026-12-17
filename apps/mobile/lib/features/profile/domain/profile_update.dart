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
    this.dailyKcalGoal,
    this.activityLevel,
  });

  final String name;
  final String timezone;
  final double? heightCm;
  final double? weightKg;
  final DateTime? dateOfBirth;
  final String? sex;
  final int dailyWaterGoalMl;
  final int dailyStepGoal;

  /// null = use the estimate.
  final int? dailyKcalGoal;
  final String? activityLevel;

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
    'daily_kcal_goal': dailyKcalGoal,
    'activity_level': activityLevel,
  };
}

/// Choices for `sex` (null = prefer not to say).
const sexOptions = <String?, String>{
  null: 'Prefer not to say',
  'female': 'Female',
  'male': 'Male',
  'other': 'Other',
};

/// Choices for `activity_level` (null counts as sedentary on the API).
const activityOptions = <String?, String>{
  null: 'Not set',
  'sedentary': 'Mostly sitting',
  'light': 'Lightly active (1–3 workouts a week)',
  'moderate': 'Moderately active (3–5 a week)',
  'active': 'Very active (6–7 a week)',
  'very_active': 'Extra active (physical job + training)',
};

/// One line about the calorie goal for the profile and the form.
String kcalTargetLine(KcalTarget? t) {
  if (t == null || t.value == null) {
    if (t != null && t.missing.contains('adult')) {
      return 'No estimate under 18. You can set your own goal.';
    }
    return 'Add weight, height and date of birth for an estimate, '
        'or set your own goal.';
  }
  final n = formatKcal(t.value!);
  return t.custom
      ? 'Your goal: $n kcal a day'
      : 'Estimate: $n kcal a day (what you burn on a typical day)';
}

String formatKcal(int v) {
  final s = '$v';
  return s.length > 3
      ? '${s.substring(0, s.length - 3)},${s.substring(s.length - 3)}'
      : s;
}

/// Shown wherever the estimate is.
const kcalDisclaimer =
    'An estimate (Mifflin-St Jeor formula), not medical or diet advice. '
    'Talk to a doctor or dietitian before changing how you eat.';

/// Short label for the profile list.
String activityLabel(String? level) => switch (level) {
  'sedentary' => 'Mostly sitting',
  'light' => 'Lightly active',
  'moderate' => 'Moderately active',
  'active' => 'Very active',
  'very_active' => 'Extra active',
  _ => '—',
};

/// Under the goal field: what an empty field means, then the disclaimer.
String kcalFieldHelper(KcalTarget? t) {
  final s = t?.suggested;
  final lead = s == null
      ? 'Leave empty to use our estimate once weight, height and date of '
            'birth are set.'
      : 'Leave empty to use our estimate: ${formatKcal(s)} kcal.';
  return '$lead $kcalDisclaimer';
}

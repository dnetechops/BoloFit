/// Mirrors UpdateProfileRequest on the API.
abstract final class ProfileValidators {
  static String? Function(String?) optionalNumber(
    num min,
    num max,
    String unit,
  ) => (v) {
    final s = v?.trim() ?? '';
    if (s.isEmpty) return null;
    final n = num.tryParse(s);
    if (n == null) return 'Enter a number';
    if (n < min || n > max) return 'Between $min and $max $unit';
    return null;
  };

  static String? Function(String?) requiredInt(int min, int max, String unit) =>
      (v) {
        final n = int.tryParse(v?.trim() ?? '');
        if (n == null) return 'Enter a whole number';
        if (n < min || n > max) return 'Between $min and $max $unit';
        return null;
      };

  static final height = optionalNumber(50, 272, 'cm');
  static final weight = optionalNumber(20, 400, 'kg');
  static final waterGoal = requiredInt(250, 10000, 'ml');
  static final stepGoal = requiredInt(500, 100000, 'steps');

  /// Empty = use the estimate.
  static String? kcalGoal(String? v) {
    final s = v?.trim() ?? '';
    if (s.isEmpty) return null;
    final n = int.tryParse(s);
    if (n == null) return 'Enter a whole number';
    if (n < 800 || n > 6000) return 'Between 800 and 6000 kcal';
    return null;
  }

  static String? Function(String?) timezone(Set<String> known) => (v) {
    final s = v?.trim() ?? '';
    if (s.isEmpty) return 'Pick a timezone';
    if (!known.contains(s)) return 'Unknown timezone';
    return null;
  };

  static double? parseOptionalDouble(String text) =>
      text.trim().isEmpty ? null : double.parse(text.trim());
}

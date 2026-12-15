/// Field rules for the confirmation card. Same limits as ConfirmVoiceLogRequest.
library;

double? parseNumber(String? v) {
  final t = v?.trim().replaceAll(',', '.') ?? '';
  return t.isEmpty ? null : double.tryParse(t);
}

int? parseInt(String? v) {
  final n = parseNumber(v);
  return n == null || n != n.roundToDouble() ? null : n.toInt();
}

String? _range(
  String? v,
  double min,
  double max, {
  bool required = false,
  bool integer = false,
  String unit = '',
}) {
  final t = v?.trim() ?? '';
  if (t.isEmpty) return required ? 'Required' : null;
  final n = integer ? parseInt(t)?.toDouble() : parseNumber(t);
  if (n == null) return integer ? 'Whole number' : 'Number';
  if (n < min || n > max) {
    String f(double x) => x == x.roundToDouble() ? x.toInt().toString() : '$x';
    return 'Between ${f(min)} and ${f(max)}$unit';
  }
  return null;
}

String? validateFoodName(String? v) => (v?.trim().isEmpty ?? true)
    ? 'Name the food'
    : (v!.trim().length > 100 ? 'Too long' : null);

String? validateQty(String? v) => _range(v, 0.01, 10000);

String? validateExerciseName(String? v) =>
    (v?.trim().isEmpty ?? true) ? 'Name the exercise' : null;

String? validateDurationMin(String? v) => _range(v, 1, 1440);

String? validateDistanceKm(String? v) => _range(v, 0.01, 1000);

String? validateSets(String? v) => _range(v, 1, 100, integer: true);

String? validateReps(String? v) => _range(v, 1, 1000, integer: true);

String? validateWeightKg(String? v) => _range(v, 0.1, 1000);

String? validateWaterMl(String? v) =>
    _range(v, 1, 10000, required: true, unit: ' ml');

String? validateSleepHours(String? v) =>
    _range(v, 0.25, 24, required: true, unit: ' h');

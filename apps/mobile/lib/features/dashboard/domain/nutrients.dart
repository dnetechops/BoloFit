import 'dashboard.dart';

/// Micronutrients in what the user logged (`NutrientTotals` in openapi.yaml).
/// USDA values for the foods we know, dishes from a typical home recipe; foods
/// we don't know are left out, never guessed. Amounts only: the app shows no target and gives no advice.
class NutrientTotal {
  const NutrientTotal({
    required this.key,
    required this.name,
    required this.unit,
    required this.amount,
    required this.foodsCounted,
    required this.foodsTotal,
  });

  factory NutrientTotal.fromJson(Map<String, dynamic> j) => NutrientTotal(
    key: j['key'] as String,
    name: j['name'] as String,
    unit: j['unit'] as String,
    amount: (j['amount'] as num).toDouble(),
    foodsCounted: (j['foods_counted'] as num).toInt(),
    foodsTotal: (j['foods_total'] as num).toInt(),
  );

  final String key;
  final String name;
  final String unit;
  final double amount;
  final int foodsCounted;
  final int foodsTotal;

  /// "11.1 µg", "11.1+ µg" when some foods had no value, "—" when none had.
  String get label => nutrientLabel(
    foodsCounted == 0 ? null : amount,
    unit,
    partial: foodsCounted < foodsTotal,
  );
}

/// The week's average per day (`Week.nutrient_averages`).
class NutrientAverage {
  const NutrientAverage({
    required this.key,
    required this.name,
    required this.unit,
    required this.amount,
    required this.incomplete,
  });

  factory NutrientAverage.fromJson(Map<String, dynamic> j) => NutrientAverage(
    key: j['key'] as String,
    name: j['name'] as String,
    unit: j['unit'] as String,
    amount: (j['amount'] as num?)?.toDouble(),
    incomplete: j['incomplete'] as bool,
  );

  final String key;
  final String name;
  final String unit;
  final double? amount;
  final bool incomplete;

  String get label => nutrientLabel(amount, unit, partial: incomplete);
}

List<NutrientTotal> nutrientTotals(Object? json) => [
  for (final n in json as List? ?? const [])
    NutrientTotal.fromJson(n as Map<String, dynamic>),
];

List<NutrientAverage> nutrientAverages(Object? json) => [
  for (final n in json as List? ?? const [])
    NutrientAverage.fromJson(n as Map<String, dynamic>),
];

/// 0.04 -> "0.04", 2.214 -> "2.2", 1288.4 -> "1,288". Null -> "—".
String nutrientLabel(double? v, String unit, {bool partial = false}) {
  if (v == null) return '—';
  final String n;
  if (v == 0) {
    n = '0';
  } else if (v < 1) {
    n = v.toStringAsFixed(2).replaceFirst(RegExp(r'0$'), '');
  } else if (v < 100) {
    final r = (v * 10).round() / 10;
    n = r == r.roundToDouble() ? r.toInt().toString() : r.toStringAsFixed(1);
  } else {
    n = formatThousands(v.round());
  }
  return '$n${partial ? '+' : ''} $unit';
}

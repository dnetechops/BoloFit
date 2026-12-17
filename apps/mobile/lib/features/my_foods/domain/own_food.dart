/// Calories the user typed for a food we don't know (M26). Private: used only
/// for their own logs, and only when our food list has no value.
/// Mirrors `OwnFood` in packages/contracts/openapi.yaml.
library;

import '../../dashboard/domain/day_summary.dart' show formatNumber;
import '../../voice_log/domain/draft_validators.dart';

class OwnFood {
  const OwnFood({
    required this.id,
    required this.name,
    required this.kcal,
    this.unit,
    this.per100 = false,
  });

  factory OwnFood.fromJson(Map<String, dynamic> j) => OwnFood(
    id: j['id'] as int,
    name: j['name'] as String,
    unit: j['unit'] as String?,
    kcal: (j['kcal'] as num).toDouble(),
    per100: j['per_100'] as bool? ?? false,
  );

  final int id;
  final String name;

  /// Null = one serving.
  final String? unit;

  /// For 1 unit, or for 100 g / ml when [per100].
  final double kcal;
  final bool per100;

  /// kcal for qty = 1 of [unit], as the server computes it.
  double get kcalPerQty => per100 ? kcal / 100 : kcal;

  /// "120 kcal per serving", "350 kcal per 100 g".
  String get line => '${formatNumber(kcal)} kcal ${amountLabel(unit)}';

  /// Whether this is the value for [name] + [unit] on a card (same rules as
  /// the server, minus spelling variants: the server re-checks on save).
  bool fits(String name, String? unit) =>
      normalizeFoodName(name) == this.name &&
      normalizeUnit(unit) == (this.unit ?? '');
}

/// The result of saving: the food and how many saved meals got calories.
class OwnFoodSaved {
  const OwnFoodSaved(this.food, this.mealsUpdated);

  final OwnFood food;
  final int mealsUpdated;
}

const per100Units = {'g', 'ml'};

String normalizeFoodName(String name) =>
    name.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

String normalizeUnit(String? unit) => (unit ?? '').trim().toLowerCase();

/// "per serving", "per bowl", "per 100 g".
String amountLabel(String? unit) {
  final u = normalizeUnit(unit);
  if (u.isEmpty) return 'per serving';
  return per100Units.contains(u) ? 'per 100 $u' : 'per $u';
}

/// The field label in the add sheet: "Calories in one serving" etc.
String kcalFieldLabel(String? unit) {
  final u = normalizeUnit(unit);
  if (u.isEmpty) return 'Calories in one serving';
  return per100Units.contains(u) ? 'Calories in 100 $u' : 'Calories in one $u';
}

/// Shown under the field, and the snackbar after saving.
const ownFoodNote =
    'Only you see this number. It counts for this food in your logs when our '
    'food list has none.';

String ownFoodSavedMessage(OwnFoodSaved r) => switch (r.mealsUpdated) {
  0 => 'Saved ${r.food.name}.',
  1 => 'Saved ${r.food.name}. 1 saved meal updated.',
  final n => 'Saved ${r.food.name}. $n saved meals updated.',
};

/// 0 to 5000, like the server. Null = valid.
String? validateOwnKcal(String? v) {
  final n = parseNumber(v);
  if (n == null) return 'Enter the calories';
  if (n < 0) return "Calories can't be negative";
  if (n > 5000) return 'Enter up to 5000 kcal';
  return null;
}

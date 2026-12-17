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

  /// "120 kcal per serving", "350 kcal per 100 g".
  String get line => '${formatNumber(kcal)} kcal ${amountLabel(unit)}';
}

/// The result of saving: the food and how many saved meals got calories.
class OwnFoodSaved {
  const OwnFoodSaved(this.food, this.mealsUpdated, {this.entered});

  /// As stored: the server writes units one way ("katoris" -> katori, 1 kg
  /// -> per 100 g).
  final OwnFood food;
  final int mealsUpdated;

  /// The number the user typed, for the unit they typed.
  final double? entered;

  /// kcal for qty 1 of the unit as the user typed it, to show on the card
  /// before saving (the server recomputes on save).
  double? kcalPerQty(String? unit) {
    final e = entered;
    if (e == null) return null;
    return per100Units.contains(normalizeUnit(unit)) ? e / 100 : e;
  }
}

const per100Units = {'g', 'ml'};

String normalizeFoodName(String name) =>
    name.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

String normalizeUnit(String? unit) => (unit ?? '').trim().toLowerCase();

/// Plurals and common spellings as one unit, for labels only (the server
/// owns the full list: Portions.php).
const _unitNames = {
  'katoris': 'katori',
  'vati': 'katori',
  'vatis': 'katori',
  'bowls': 'bowl',
  'plates': 'plate',
  'cups': 'cup',
  'glasses': 'glass',
  'pieces': 'piece',
  'pcs': 'piece',
  'pc': 'piece',
  'slices': 'slice',
  'tablespoon': 'tbsp',
  'tablespoons': 'tbsp',
  'teaspoon': 'tsp',
  'teaspoons': 'tsp',
  'grams': 'g',
  'gram': 'g',
};

String _unitName(String u) => _unitNames[u] ?? u;

/// "per serving", "per bowl", "per 100 g".
String amountLabel(String? unit) {
  final u = normalizeUnit(unit);
  if (u.isEmpty) return 'per serving';
  return per100Units.contains(u) ? 'per 100 $u' : 'per ${_unitName(u)}';
}

/// The field label in the add sheet: "Calories in one serving" etc.
String kcalFieldLabel(String? unit) {
  final u = normalizeUnit(unit);
  if (u.isEmpty) return 'Calories in one serving';
  return per100Units.contains(u)
      ? 'Calories in 100 $u'
      : 'Calories in one ${_unitName(u)}';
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

import 'health_profile.dart';

/// GET /biomarkers/{marker}/foods (`FoodSources` in openapi.yaml): foods that
/// contain the nutrient a test relates to. General information, the same for
/// everyone whatever their result.
class FoodSources {
  const FoodSources({
    required this.nutrientName,
    required this.unit,
    required this.foods,
    required this.source,
  });

  factory FoodSources.fromJson(Map<String, dynamic> j) {
    final n = j['nutrient'] as Map<String, dynamic>?;
    return FoodSources(
      nutrientName: n?['name'] as String?,
      unit: n?['unit'] as String?,
      source: j['source'] as String,
      foods: [
        for (final f in j['foods'] as List)
          FoodSource.fromJson(f as Map<String, dynamic>),
      ],
    );
  }

  /// "Vitamin D" -> "vitamin D", for mid-sentence use.
  String? get inSentence => nutrientName == null
      ? null
      : nutrientName![0].toLowerCase() + nutrientName!.substring(1);

  /// Null for tests with no single dietary nutrient (HbA1c, lipids, TSH...).
  final String? nutrientName;
  final String? unit;
  final List<FoodSource> foods;
  final String source;
}

class FoodSource {
  const FoodSource({
    required this.name,
    required this.perServing,
    required this.servingUnit,
    required this.per100g,
    this.recipe = false,
  });

  factory FoodSource.fromJson(Map<String, dynamic> j) => FoodSource(
    name: j['name'] as String,
    perServing: (j['per_serving'] as num?)?.toDouble(),
    servingUnit: j['serving_unit'] as String?,
    per100g: (j['per_100g'] as num).toDouble(),
    recipe: j['recipe'] == true,
  );

  final String name;
  final double? perServing;
  final String? servingUnit;
  final double per100g;

  /// A dish worked out from a typical home recipe, not a single food.
  final bool recipe;

  /// "11.1 µg per piece", or per 100 g when the serving size is unknown.
  String amount(String unit) => perServing == null
      ? '${fmt1(per100g)} $unit per 100 g'
      : '${fmt1(perServing!)} $unit per ${servingUnit ?? 'serving'}';

  /// "fortified milk" -> "Fortified milk".
  /// "palak paneer" (a recipe) -> "Palak paneer *".
  String get title =>
      name[0].toUpperCase() + name.substring(1) + (recipe ? ' *' : '');
}

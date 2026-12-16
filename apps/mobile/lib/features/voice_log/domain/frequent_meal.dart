/// A usual meal (`FrequentMeal` in openapi.yaml): the same foods and slot
/// saved at least twice in 30 days. Tapping it makes a draft without Groq.
class FrequentMeal {
  const FrequentMeal({
    required this.key,
    required this.mealSlot,
    required this.label,
    required this.times,
  });

  factory FrequentMeal.fromJson(Map<String, dynamic> j) => FrequentMeal(
    key: j['key'] as String,
    mealSlot: j['meal_slot'] as String,
    label: j['label'] as String,
    times: j['times'] as int,
  );

  final String key;
  final String mealSlot;

  /// "2 roti, dal, curd".
  final String label;
  final int times;

  /// "2 roti, dal, curd · lunch".
  String get chipText => '$label · $mealSlot';
}

/// Server responses for the voice-log flow (shapes from openapi.yaml).
library;

Map<String, dynamic> entryJson(Map<String, dynamic> fields) => {
  'type': 'meal',
  'logged_at': null,
  'meal_slot': null,
  'food_items': <Object>[],
  'exercise_name': null,
  'duration_min': null,
  'distance_km': null,
  'sets': null,
  'reps': null,
  'weight_kg': null,
  'water_ml': null,
  'sleep_hours': null,
  'note': null,
  ...fields,
};

Map<String, dynamic> item(
  String name,
  num? qty,
  String? unit, {
  num? kcal,
  int? foodId,
  Map<String, dynamic>? suggestion,
}) => {
  'name': name,
  'qty': qty,
  'unit': unit,
  'food_id': foodId,
  'kcal': kcal,
  'kcal_source': kcal == null ? 'unmatched' : 'db',
  'suggestion': suggestion,
};

/// POST /voice-logs 200 body.
Map<String, dynamic> voiceLogJson({
  int id = 7,
  String transcript = '2 roti, dal and curd for lunch, then walked 30 minutes',
  List<Map<String, dynamic>>? entries,
  List<Map<String, dynamic>> scheduleChanges = const [],
  List<String> unclear = const [],
}) => {
  'data': {
    'id': id,
    'source': 'text',
    'status': 'draft',
    'transcript': transcript,
    'timezone': 'Asia/Kolkata',
    'created_at': '2026-12-14T08:00:00+00:00',
    'draft': {
      'entries': entries ?? lunchAndWalk(),
      'schedule_changes': scheduleChanges,
      'unclear': unclear,
    },
  },
};

/// The parser + FoodMatcher output for the M3 "done when" sentence.
List<Map<String, dynamic>> lunchAndWalk() => [
  entryJson({
    'logged_at': '2026-12-14T13:00',
    'meal_slot': 'lunch',
    'food_items': [
      item('roti', 2, 'piece', kcal: 240, foodId: 1),
      item('dal', null, null, kcal: 150, foodId: 2),
      item('curd', null, null, kcal: 100, foodId: 3),
    ],
    'kcal_total': 490,
    'kcal_incomplete': false,
  }),
  entryJson({
    'type': 'exercise',
    'logged_at': '2026-12-14T13:45',
    'exercise_name': 'walking',
    'duration_min': 30,
  }),
];

Map<String, dynamic> confirmedJson({int id = 7}) => {
  'data': {
    'id': id,
    'status': 'confirmed',
    'saved': {
      'meals': [11],
      'exercises': [12],
      'water': <int>[],
      'sleep': <int>[],
      'schedules': <int>[],
    },
  },
};

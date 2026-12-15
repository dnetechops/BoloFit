import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';

/// Edit or delete saved entries (PATCH/DELETE /meals, /exercises, /water,
/// /sleep). Throws only ApiException subtypes; a synced workout or night
/// answers 409.
class EntryRepository {
  const EntryRepository(this._api);

  final ApiClient _api;

  /// [items] replace the meal's list; the server recomputes kcal.
  Future<void> updateMeal(
    int id, {
    required String slot,
    required List<Map<String, Object?>> items,
  }) => _api.patchJson('/meals/$id', data: {'meal_slot': slot, 'items': items});

  Future<void> updateExercise(
    int id, {
    required String name,
    required double? durationMin,
    required double? distanceKm,
  }) => _api.patchJson(
    '/exercises/$id',
    data: {
      'name': name,
      'duration_min': durationMin,
      'distance_km': distanceKm,
    },
  );

  Future<void> updateWater(int id, int ml) =>
      _api.patchJson('/water/$id', data: {'ml': ml});

  Future<void> updateSleep(int id, double hours) =>
      _api.patchJson('/sleep/$id', data: {'hours': hours});

  /// [kind] is meals | exercises | water | sleep.
  Future<void> delete(String kind, int id) => _api.deleteJson('/$kind/$id');
}

final entryRepositoryProvider = Provider<EntryRepository>(
  (ref) => EntryRepository(ref.watch(apiClientProvider)),
);

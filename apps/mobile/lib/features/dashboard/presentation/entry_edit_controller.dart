import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../voice_log/domain/draft_validators.dart';
import '../data/entry_repository.dart';
import 'today_controller.dart';
import '../../history/presentation/history_controller.dart';

/// One editable food row in the meal sheet.
class FoodInput {
  const FoodInput({required this.name, this.qty, this.unit});

  final String name;
  final String? qty;
  final String? unit;

  Map<String, Object?> toJson() {
    final u = unit?.trim() ?? '';
    return {
      'name': name.trim(),
      'qty': parseNumber(qty),
      'unit': u.isEmpty ? null : u,
    };
  }
}

/// Saves or deletes a saved entry, then refreshes Today. Throws ApiException.
class EntryEditController {
  EntryEditController(this._ref);

  final Ref _ref;

  EntryRepository get _repo => _ref.read(entryRepositoryProvider);

  Future<void> saveMeal(int id, String slot, List<FoodInput> foods) => _then(
    _repo.updateMeal(
      id,
      slot: slot,
      items: [for (final f in foods) f.toJson()],
    ),
  );

  Future<void> saveExercise(
    int id, {
    required String name,
    String? durationMin,
    String? distanceKm,
  }) => _then(
    _repo.updateExercise(
      id,
      name: name.trim(),
      durationMin: parseNumber(durationMin),
      distanceKm: parseNumber(distanceKm),
    ),
  );

  Future<void> saveWater(int id, String ml) =>
      _then(_repo.updateWater(id, parseNumber(ml)!.round()));

  Future<void> saveSleep(int id, String hours) =>
      _then(_repo.updateSleep(id, parseNumber(hours)!));

  /// [kind] is meals | exercises | water | sleep.
  Future<void> delete(String kind, int id) => _then(_repo.delete(kind, id));

  Future<void> _then(Future<void> call) async {
    await call;
    _ref.invalidate(todayProvider);
    invalidateHistory(_ref);
  }
}

final entryEditControllerProvider = Provider<EntryEditController>(
  EntryEditController.new,
);

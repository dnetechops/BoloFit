import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/session_controller.dart';
import '../../dashboard/presentation/today_controller.dart';
import '../../history/presentation/history_controller.dart';
import '../../voice_log/data/voice_log_repository.dart';
import '../../voice_log/domain/draft_validators.dart';
import '../data/own_food_repository.dart';
import '../domain/own_food.dart';

/// Profile → My foods. Reloaded after every change.
final ownFoodsProvider = FutureProvider.autoDispose<List<OwnFood>>((ref) {
  ref.watch(currentUserProvider.select((u) => u?.id));
  return ref.watch(ownFoodRepositoryProvider).list();
});

/// Saves or deletes the user's own calories, then refreshes every screen that
/// shows meals (saving can fill saved meals). Throws ApiException.
class OwnFoodController {
  OwnFoodController(this._ref);

  final Ref _ref;

  Future<OwnFoodSaved> save({
    required String name,
    String? unit,
    required String kcal,
  }) async {
    final entered = parseNumber(kcal)!;
    final r = await _ref
        .read(ownFoodRepositoryProvider)
        .save(name: name, unit: unit, kcal: entered);
    _refresh();
    return OwnFoodSaved(r.food, r.mealsUpdated, entered: entered);
  }

  Future<void> delete(int id) async {
    await _ref.read(ownFoodRepositoryProvider).delete(id);
    _ref.invalidate(ownFoodsProvider);
  }

  void _refresh() {
    _ref.invalidate(ownFoodsProvider);
    _ref.invalidate(todayProvider);
    _ref.invalidate(frequentMealsProvider);
    invalidateHistory(_ref);
  }
}

final ownFoodControllerProvider = Provider<OwnFoodController>(
  OwnFoodController.new,
);

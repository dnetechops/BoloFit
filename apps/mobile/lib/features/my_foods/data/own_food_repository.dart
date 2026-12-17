import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../domain/own_food.dart';

/// GET/POST/DELETE /my-foods (M26). Throws only ApiException subtypes.
class OwnFoodRepository {
  const OwnFoodRepository(this._api);

  final ApiClient _api;

  Future<List<OwnFood>> list() async {
    final data = (await _api.getJson('/my-foods'))['data'] as List;
    return [for (final f in data) OwnFood.fromJson(f as Map<String, dynamic>)];
  }

  /// Add or replace (same name + unit). The server also fills this food's
  /// unknown calories in saved meals.
  Future<OwnFoodSaved> save({
    required String name,
    String? unit,
    required double kcal,
  }) async {
    final u = unit?.trim() ?? '';
    final body = await _api.postJson(
      '/my-foods',
      data: {'name': name.trim(), 'unit': u.isEmpty ? null : u, 'kcal': kcal},
    );
    final meta = body['meta'] as Map<String, dynamic>? ?? const {};
    return OwnFoodSaved(
      OwnFood.fromJson(body['data'] as Map<String, dynamic>),
      (meta['meals_updated'] as num?)?.toInt() ?? 0,
    );
  }

  Future<void> delete(int id) => _api.deleteJson('/my-foods/$id');
}

final ownFoodRepositoryProvider = Provider<OwnFoodRepository>(
  (ref) => OwnFoodRepository(ref.watch(apiClientProvider)),
);

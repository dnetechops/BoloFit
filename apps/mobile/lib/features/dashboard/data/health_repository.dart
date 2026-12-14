import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../domain/api_health.dart';

class HealthRepository {
  const HealthRepository(this._api);

  final ApiClient _api;

  Future<ApiHealth> fetch() async =>
      ApiHealth.fromJson(await _api.getJson('/health'));
}

final healthRepositoryProvider = Provider<HealthRepository>(
  (ref) => HealthRepository(ref.watch(apiClientProvider)),
);

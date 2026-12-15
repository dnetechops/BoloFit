import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../domain/day_summary.dart';

class DayRepository {
  const DayRepository(this._api);

  final ApiClient _api;

  /// GET /days/today ("today" in the user's profile timezone, resolved server side).
  Future<DaySummary> today() async => DaySummary.fromJson(
    (await _api.getJson('/days/today'))['data'] as Map<String, dynamic>,
  );
}

final dayRepositoryProvider = Provider<DayRepository>(
  (ref) => DayRepository(ref.watch(apiClientProvider)),
);

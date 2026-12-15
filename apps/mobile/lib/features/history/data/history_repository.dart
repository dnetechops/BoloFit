import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../dashboard/domain/day_summary.dart';
import '../domain/week.dart';

class HistoryRepository {
  const HistoryRepository(this._api);

  final ApiClient _api;

  /// GET /weeks/{date}: the Monday-Sunday week holding [date] (or "today").
  Future<Week> week(String date) async => Week.fromJson(
    (await _api.getJson('/weeks/$date'))['data'] as Map<String, dynamic>,
  );

  /// GET /days/{date}: every entry of one local day.
  Future<DaySummary> day(String date) async => DaySummary.fromJson(
    (await _api.getJson('/days/$date'))['data'] as Map<String, dynamic>,
  );
}

final historyRepositoryProvider = Provider<HistoryRepository>(
  (ref) => HistoryRepository(ref.watch(apiClientProvider)),
);

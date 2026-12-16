import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../domain/health_records.dart';

/// POST /health-sync/*. Batches are idempotent on the API, so a retry is safe.
class HealthSyncRepository {
  const HealthSyncRepository(this._api);

  final ApiClient _api;

  Future<void> dailyMetrics(HealthSourceId source, List<DailyMetric> rows) =>
      _send(
        '/health-sync/daily-metrics',
        'metrics',
        source,
        rows,
        62,
        (r) => r.toJson(),
      );

  Future<void> workouts(HealthSourceId source, List<WorkoutRecord> rows) =>
      _send(
        '/health-sync/workouts',
        'workouts',
        source,
        rows,
        200,
        (r) => r.toJson(),
      );

  Future<void> sleep(HealthSourceId source, List<SleepSession> rows) => _send(
    '/health-sync/sleep',
    'sessions',
    source,
    rows,
    60,
    (r) => r.toJson(),
  );

  Future<void> body(HealthSourceId source, List<BodyDay> rows) => _send(
    '/health-sync/body',
    'measurements',
    source,
    rows,
    62,
    (r) => r.toJson(),
  );

  /// 403 health_consent_required when vitals consent is off.
  Future<void> vitals(HealthSourceId source, List<VitalSample> rows) => _send(
    '/health-sync/vitals',
    'readings',
    source,
    rows,
    500,
    (r) => r.toJson(),
  );

  Future<void> _send<T>(
    String path,
    String key,
    HealthSourceId source,
    List<T> rows,
    int max,
    Map<String, dynamic> Function(T) toJson,
  ) async {
    for (var i = 0; i < rows.length; i += max) {
      final chunk = rows.sublist(
        i,
        i + max > rows.length ? rows.length : i + max,
      );
      await _api.postJson(
        path,
        data: {
          'source': source,
          key: [for (final r in chunk) toJson(r)],
        },
      );
    }
  }
}

final healthSyncRepositoryProvider = Provider<HealthSyncRepository>(
  (ref) => HealthSyncRepository(ref.watch(apiClientProvider)),
);

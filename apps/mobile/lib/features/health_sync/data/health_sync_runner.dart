import '../../../core/api/api_exception.dart';
import '../domain/health_records.dart';
import 'health_source.dart';
import 'health_sync_repository.dart';
import 'health_sync_store.dart';

/// One sync, shared by the app (HealthSyncController) and the background job:
/// read the window from the phone's health store, upload it, remember when.
class HealthSyncRunner {
  const HealthSyncRunner({
    required this.source,
    required this.repo,
    required this.store,
  });

  final HealthSource source;
  final HealthSyncRepository repo;
  final HealthSyncStore store;

  /// Returns whether vitals are still on: a 403 on vitals means consent was
  /// withdrawn (maybe on another phone), so this phone stops reading them.
  Future<bool> run({
    required int userId,
    required DateTime now,
    required DateTime? last,
    required bool vitals,
  }) async {
    final w = syncWindow(now, last);
    final id = source.source;

    final metrics = await source.dailyMetrics(w.from, w.to);
    final workouts = await source.workouts(w.from, w.to);
    final sleep = mergeSleep(await source.sleep(w.from, w.to))
        .where((s) => !s.end.isBefore(w.from))
        .toList();
    final body = await source.body(w.from, w.to);

    if (metrics.isNotEmpty) await repo.dailyMetrics(id, metrics);
    if (workouts.isNotEmpty) await repo.workouts(id, workouts);
    if (sleep.isNotEmpty) await repo.sleep(id, sleep);
    if (body.isNotEmpty) await repo.body(id, body);

    var vitalsOn = vitals;
    if (vitals) {
      final readings = await source.vitals(w.from, w.to);
      if (readings.isNotEmpty) {
        try {
          await repo.vitals(id, readings);
        } on ServerException catch (e) {
          if (e.statusCode != 403) rethrow;
          vitalsOn = false;
        }
      }
    }

    await store.write(
      userId,
      HealthSyncMark(connected: true, lastSync: now, vitals: vitalsOn),
    );
    return vitalsOn;
  }
}

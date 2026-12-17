import 'dart:convert';

import 'package:bolofit/core/api/api_client.dart';
import 'package:bolofit/features/health_sync/data/background_sync.dart';
import 'package:bolofit/features/health_sync/data/health_source.dart';
import 'package:bolofit/features/health_sync/data/health_sync_repository.dart';
import 'package:bolofit/features/health_sync/data/health_sync_store.dart';
import 'package:bolofit/features/health_sync/domain/health_records.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

void main() {
  late FakeApi api;
  late MemorySessionStorage session;
  late FakeHealthSource health;
  late MemoryHealthSyncStore store;
  final now = DateTime(2026, 12, 17, 14);
  final ok = {
    'data': {'received': 1, 'created': 1, 'updated': 0},
  };

  setUp(() {
    api = FakeApi()
      ..on('POST /health-sync/daily-metrics', 200, ok)
      ..on('POST /health-sync/vitals', 200, ok);
    session = MemorySessionStorage(
      token: '1|abc',
      userJson: jsonEncode(userJson()),
    );
    health = FakeHealthSource()
      ..metrics = [DailyMetric(day: DateTime(2026, 12, 17), steps: 4200)];
    store = MemoryHealthSyncStore();
  });

  Future<BackgroundOutcome> run() => runBackgroundHealthSync(
    session: session,
    source: health,
    store: store,
    repoFor: (tokens) => HealthSyncRepository(
      ApiClient(
        baseUrl: testEnv.apiBaseUrl,
        tokens: tokens,
        dio: Dio()..httpClientAdapter = api,
      ),
    ),
    now: () => now,
  );

  test(
    'connected and due: uploads with the saved token, marks the time',
    () async {
      store.marks[1] = HealthSyncMark(
        connected: true,
        lastSync: now.subtract(const Duration(hours: 2)),
      );
      expect(await run(), BackgroundOutcome.synced);
      final call = api.calls('POST /health-sync/daily-metrics').single;
      expect(call.headers['Authorization'], 'Bearer 1|abc');
      expect(store.marks[1]!.lastSync, now);
    },
  );

  test('signed out: does nothing', () async {
    session = MemorySessionStorage();
    expect(await run(), BackgroundOutcome.signedOut);
    expect(api.requests, isEmpty);
  });

  test('never connected on this phone: does nothing', () async {
    expect(await run(), BackgroundOutcome.notConnected);
    expect(health.windows, isEmpty);
  });

  test('the app synced 10 minutes ago: skips', () async {
    store.marks[1] = HealthSyncMark(
      connected: true,
      lastSync: now.subtract(const Duration(minutes: 10)),
    );
    expect(await run(), BackgroundOutcome.tooSoon);
    expect(api.requests, isEmpty);
  });

  test(
    'Android said no to background reads: skips, app still syncs on open',
    () async {
      store.marks[1] = const HealthSyncMark(connected: true);
      health.backgroundGrant = false;
      expect(await run(), BackgroundOutcome.noBackgroundAccess);
      expect(health.windows, isEmpty);
    },
  );

  test('Health Connect uninstalled: skips', () async {
    store.marks[1] = const HealthSyncMark(connected: true);
    health.availabilityResult = HealthAvailability.notInstalled;
    expect(await run(), BackgroundOutcome.unavailable);
  });

  test(
    'vitals consent withdrawn elsewhere: a 403 turns vitals off here',
    () async {
      store.marks[1] = const HealthSyncMark(connected: true, vitals: true);
      health.vitalSamples = [
        VitalSample(
          externalId: 'o2-1',
          kind: 'spo2',
          value: 97,
          at: DateTime(2026, 12, 17, 9),
        ),
      ];
      api.on('POST /health-sync/vitals', 403, {
        'message': 'Consent needed',
        'code': 'health_consent_required',
      });
      expect(await run(), BackgroundOutcome.synced);
      expect(store.marks[1]!.vitals, isFalse);
    },
  );
}

import 'dart:convert';

import 'package:bolofit/features/health_sync/data/health_source.dart';
import 'package:bolofit/features/health_sync/data/health_sync_store.dart';
import 'package:bolofit/features/health_sync/domain/health_records.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

void main() {
  late FakeApi api;
  late MemorySessionStorage storage;
  late FakeHealthSource health;
  late MemoryHealthSyncStore store;
  late FakeBackgroundSync background;
  late int userId;

  final ok = {
    'data': {'received': 1, 'created': 1, 'updated': 0},
  };

  setUp(() {
    final user = userJson();
    userId = user['id'] as int;
    api = FakeApi()
      ..on('GET /me', 200, {'data': user})
      ..on('POST /health-sync/daily-metrics', 200, ok)
      ..on('POST /health-sync/workouts', 200, ok)
      ..on('POST /health-sync/sleep', 200, ok)
      ..on('POST /health-sync/body', 200, ok)
      ..on('POST /health-sync/vitals', 200, ok);
    storage = MemorySessionStorage(token: '1|abc', userJson: jsonEncode(user));
    final today = startOfDay(DateTime.now());
    health = FakeHealthSource()
      ..metrics = [DailyMetric(day: today, steps: 5400, activeKcal: 210)]
      ..workoutRecords = [
        WorkoutRecord(
          externalId: 'HK-1',
          name: 'Running',
          start: today.add(const Duration(hours: 6)),
          end: today.add(const Duration(hours: 6, minutes: 30)),
          distanceKm: 5,
        ),
      ]
      ..sleepSamples = [
        SleepSample(
          id: 's',
          start: today.subtract(const Duration(hours: 1)),
          end: today.add(const Duration(hours: 6)),
        ),
      ];
    store = MemoryHealthSyncStore();
    background = FakeBackgroundSync();
  });

  Future<void> boot(WidgetTester tester) => pumpApp(
    tester,
    api: api,
    storage: storage,
    health: health,
    healthStore: store,
    background: background,
  );

  int posts() =>
      api.calls('POST /health-sync/daily-metrics').length +
      api.calls('POST /health-sync/workouts').length +
      api.calls('POST /health-sync/sleep').length;

  testWidgets('connect: ask once, then upload steps, workouts and sleep', (
    tester,
  ) async {
    await boot(tester);
    expect(find.byKey(const Key('health-connect')), findsOneWidget);
    expect(health.calls, isEmpty, reason: 'no permission prompt on launch');
    expect(posts(), 0);

    await tester.tap(find.byKey(const Key('health-connect-button')));
    await tester.pumpAndSettle();

    expect(health.calls, ['request', 'request-background']);
    expect(background.enabled, isTrue, reason: 'background job scheduled');
    final metrics = api.lastBody('POST /health-sync/daily-metrics');
    expect(metrics['source'], 'healthkit');
    expect((metrics['metrics'] as List).single, containsPair('steps', 5400));
    final workout =
        (api.lastBody('POST /health-sync/workouts')['workouts'] as List).single
            as Map;
    expect(workout['external_id'], 'HK-1');
    final night =
        (api.lastBody('POST /health-sync/sleep')['sessions'] as List).single
            as Map;
    expect(night['hours'], 7);

    expect(store.marks[userId]!.connected, isTrue);
    expect(find.byKey(const Key('health-connect')), findsNothing);
    expect(find.text('Synced from Apple Health just now'), findsOneWidget);
    expect(
      api.calls('GET /dashboard/today'),
      hasLength(2),
      reason: 'Today reloads after a sync',
    );
    // First sync reads 7 days.
    expect(
      health.windows.single.$1,
      startOfDay(DateTime.now()).subtract(const Duration(days: 6)),
    );
  });

  testWidgets('heart numbers and a scale reading upload with the rest', (
    tester,
  ) async {
    final today = startOfDay(DateTime.now());
    health
      ..metrics = [
        DailyMetric(day: today, steps: 5400, restingHr: 58, hrvMs: 41.26),
      ]
      ..bodyDays = [BodyDay(day: today, weightKg: 71.24, bodyFatPct: 22.5)];
    store.marks[userId] = const HealthSyncMark(connected: true);
    await boot(tester);

    final m =
        (api.lastBody('POST /health-sync/daily-metrics')['metrics'] as List)
                .single
            as Map;
    expect(m['resting_hr'], 58);
    expect(m['hrv_ms'], 41.3);
    final body = api.lastBody('POST /health-sync/body');
    expect(body['source'], 'healthkit');
    expect(body['measurements'], [
      {'day': formatDay(today), 'weight_kg': 71.24, 'body_fat_pct': 22.5},
    ]);
  });

  testWidgets('vitals are read only after the user turned them on', (
    tester,
  ) async {
    health.vitalSamples = [
      VitalSample(
        externalId: 'bp-1',
        kind: 'bp',
        value: 128,
        value2: 82,
        at: DateTime.now().subtract(const Duration(hours: 1)),
      ),
    ];
    store.marks[userId] = const HealthSyncMark(connected: true);
    await boot(tester);
    expect(health.calls, isNot(contains('read-vitals')));
    expect(api.calls('POST /health-sync/vitals'), isEmpty);
  });

  testWidgets('vitals on: uploaded with the rest; a 403 turns them off', (
    tester,
  ) async {
    health.vitalSamples = [
      VitalSample(
        externalId: 'g-1',
        kind: 'glucose',
        value: 104,
        at: DateTime.now().subtract(const Duration(hours: 1)),
      ),
    ];
    store.marks[userId] = const HealthSyncMark(connected: true, vitals: true);
    await boot(tester);
    final r =
        (api.lastBody('POST /health-sync/vitals')['readings'] as List).single
            as Map;
    expect(r['kind'], 'glucose');
    expect(store.marks[userId]!.vitals, isTrue);

    // Consent withdrawn on another phone: the API refuses; stop reading.
    api.on('POST /health-sync/vitals', 403, {
      'message': 'Turn on your health profile first.',
      'code': 'health_consent_required',
    });
    await tester.fling(
      find.byType(Scrollable).first,
      const Offset(0, 400),
      1000,
    );
    await tester.pumpAndSettle();
    expect(api.calls('POST /health-sync/vitals'), hasLength(2));
    expect(store.marks[userId]!.vitals, isFalse);
    expect(find.textContaining("Couldn't read"), findsNothing);
  });

  testWidgets('no scale: no body upload', (tester) async {
    store.marks[userId] = const HealthSyncMark(connected: true);
    await boot(tester);
    expect(api.calls('POST /health-sync/daily-metrics'), hasLength(1));
    expect(api.calls('POST /health-sync/body'), isEmpty);
  });

  testWidgets('already connected: syncs on open without asking', (
    tester,
  ) async {
    final last = DateTime.now().subtract(const Duration(hours: 3));
    store.marks[userId] = HealthSyncMark(connected: true, lastSync: last);
    await boot(tester);

    expect(health.calls, isEmpty);
    expect(posts(), 3);
    expect(
      health.windows.single.$1,
      startOfDay(last).subtract(const Duration(days: 1)),
    );
    expect(store.marks[userId]!.lastSync!.isAfter(last), isTrue);
  });

  testWidgets('connected users get the background job; signing out stops it', (
    tester,
  ) async {
    store.marks[userId] = HealthSyncMark(
      connected: true,
      lastSync: DateTime.now().subtract(const Duration(hours: 3)),
    );
    api.on('POST /auth/logout', 204);
    await boot(tester);
    expect(background.calls, ['enable']);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('logout')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.byKey(const Key('logout')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('logout-confirm')));
    await tester.pumpAndSettle();
    expect(background.calls.last, 'disable');
  });

  testWidgets('synced a minute ago: open does not sync again', (tester) async {
    store.marks[userId] = HealthSyncMark(
      connected: true,
      lastSync: DateTime.now().subtract(const Duration(minutes: 1)),
    );
    await boot(tester);

    expect(posts(), 0);
    expect(find.text('Synced from Apple Health 1 min ago'), findsOneWidget);
  });

  testWidgets('pull to refresh forces a sync and reloads Today', (
    tester,
  ) async {
    store.marks[userId] = HealthSyncMark(
      connected: true,
      lastSync: DateTime.now().subtract(const Duration(minutes: 1)),
    );
    await boot(tester);
    expect(posts(), 0);

    await tester.fling(find.byType(ListView).first, const Offset(0, 400), 1000);
    await tester.pumpAndSettle();

    expect(posts(), 3);
    expect(api.calls('GET /dashboard/today').length, greaterThanOrEqualTo(2));
  });

  testWidgets('nothing new in Health: no uploads, still marked synced', (
    tester,
  ) async {
    health
      ..metrics = []
      ..workoutRecords = []
      ..sleepSamples = [];
    store.marks[userId] = const HealthSyncMark(connected: true);
    await boot(tester);

    expect(posts(), 0);
    expect(store.marks[userId]!.lastSync, isNotNull);
  });

  testWidgets('Android without Health Connect: offers the install', (
    tester,
  ) async {
    health.availabilityResult = HealthAvailability.notInstalled;
    await boot(tester);

    expect(find.text('Install Health Connect'), findsOneWidget);
    await tester.tap(find.byKey(const Key('health-connect-button')));
    await tester.pumpAndSettle();

    expect(health.calls, ['install']);
    expect(posts(), 0);
  });

  testWidgets('access refused: says how to fix, uploads nothing', (
    tester,
  ) async {
    health.grant = false;
    await boot(tester);

    await tester.tap(find.byKey(const Key('health-connect-button')));
    await tester.pumpAndSettle();

    expect(
      find.text('No access given. You can allow it in Apple Health.'),
      findsOneWidget,
    );
    expect(posts(), 0);
    expect(store.marks[userId], isNull);
  });

  testWidgets('access revoked in Settings (Android): back to Connect', (
    tester,
  ) async {
    health.access = false;
    store.marks[userId] = const HealthSyncMark(connected: true);
    await boot(tester);

    expect(posts(), 0);
    expect(find.byKey(const Key('health-connect')), findsOneWidget);
    expect(store.marks[userId]!.connected, isFalse);
  });

  testWidgets('upload fails: shows the error, keeps the old sync time', (
    tester,
  ) async {
    api.on('POST /health-sync/daily-metrics', 500, {'message': 'Server Error'});
    final last = DateTime.now().subtract(const Duration(hours: 2));
    store.marks[userId] = HealthSyncMark(connected: true, lastSync: last);
    await boot(tester);

    final status = tester.widget<Text>(
      find.byKey(const Key('health-sync-status')),
    );
    expect(status.data, isNot(startsWith('Synced')));
    expect(status.data, isNot(startsWith('Syncing')));
    expect(store.marks[userId]!.lastSync, last);
    expect(find.text('Hi Asha 👋'), findsOneWidget);
  });
}

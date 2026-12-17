import 'package:bolofit/app/app.dart';
import 'package:bolofit/core/api/api_client.dart';
import 'package:bolofit/core/auth/token_storage.dart';
import 'package:bolofit/core/config/clock.dart';
import 'package:bolofit/core/config/device_timezone.dart';
import 'package:bolofit/core/config/env.dart';
import 'package:bolofit/features/account/data/device_actions.dart';
import 'package:bolofit/features/health_profile/data/incoming_files.dart';
import 'package:bolofit/features/health_profile/data/report_scanner.dart';
import 'package:bolofit/features/health_sync/data/background_sync.dart';
import 'package:bolofit/features/health_sync/data/health_source.dart';
import 'package:bolofit/features/health_sync/data/health_sync_store.dart';
import 'package:bolofit/features/schedule/data/reminder_scheduler.dart';
import 'package:bolofit/features/voice_log/data/pending_log_store.dart';
import 'package:bolofit/features/voice_log/data/voice_recorder.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';

const testEnv = Env(apiBaseUrl: 'http://api.test/api/v1', appName: 'BoloFit');

/// Boots the real app (router, session, API client) against a fake HTTP layer.
Future<void> pumpApp(
  WidgetTester tester, {
  required FakeApi api,
  required MemorySessionStorage storage,
  String deviceTimezone = 'Asia/Kolkata',
  FakeVoiceRecorder? recorder,
  FakeReminderScheduler? reminders,
  FakeHealthSource? health,
  MemoryHealthSyncStore? healthStore,
  FakeDeviceActions? device,
  FakeReportScanner? scanner,
  FakeIncomingFiles? incoming,
  FakeBackgroundSync? background,
  MemoryPendingLogStore? pending,
  // Late in the day so no one-off "today" reminders are left to plan.
  DateTime? now,
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);

  api.on('GET /health', 200, {
    'status': 'ok',
    'app': 'BoloFit',
    'version': '0.3.0',
  });

  if (!api.routes.containsKey('GET /dashboard/today')) {
    api.on('GET /dashboard/today', 200, {'data': dashboardJson()});
  }

  if (!api.routes.containsKey('GET /weeks/today')) {
    api.on('GET /weeks/today', 200, {'data': weekJson()});
  }

  if (!api.routes.containsKey('GET /schedules')) {
    api.on('GET /schedules', 200, {'data': <Object>[]});
  }

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        envProvider.overrideWithValue(testEnv),
        sessionStorageProvider.overrideWithValue(storage),
        dioProvider.overrideWithValue(Dio()..httpClientAdapter = api),
        deviceTimezoneProvider.overrideWith((ref) async => deviceTimezone),
        clockProvider.overrideWithValue(
          () => now ?? DateTime(2026, 12, 15, 23, 59),
        ),
        // Never touch the real microphone plugin in tests.
        voiceRecorderProvider.overrideWithValue(
          recorder ?? FakeVoiceRecorder(),
        ),
        // Never touch the real notifications plugin in tests.
        reminderSchedulerProvider.overrideWithValue(
          reminders ?? FakeReminderScheduler(),
        ),
        // Never touch HealthKit / Health Connect or secure storage in tests.
        healthSourceProvider.overrideWithValue(health ?? FakeHealthSource()),
        healthSyncStoreProvider.overrideWithValue(
          healthStore ?? MemoryHealthSyncStore(),
        ),
        // Never touch the OS background scheduler in tests.
        backgroundSyncProvider.overrideWithValue(
          background ?? FakeBackgroundSync(),
        ),
        // Never open the real share sheet or browser in tests.
        deviceActionsProvider.overrideWithValue(device ?? FakeDeviceActions()),
        // Never open the real camera or load the OCR model in tests.
        reportScannerProvider.overrideWithValue(scanner ?? FakeReportScanner()),
        incomingFilesProvider.overrideWithValue(
          incoming ?? FakeIncomingFiles(),
        ),
        // Offline logs (M29) never touch the real file system in tests.
        pendingLogStoreProvider.overrideWithValue(
          pending ?? MemoryPendingLogStore(),
        ),
      ],
      child: const App(),
    ),
  );
  await tester.pumpAndSettle();
}

/// Taps a bottom-navigation tab (Home, Nutrition, Health, Profile).
Future<void> tapTab(WidgetTester tester, String label) => tester.tap(
  find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
);

/// Home → This week.
Future<void> openWeek(WidgetTester tester) async {
  await tapTab(tester, 'Home');
  await tester.pumpAndSettle();
  final card = find.byKey(const Key('today-week'));
  await tester.scrollUntilVisible(
    card,
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(card);
}

/// Home → Reminders (bell in the app bar).
Future<void> openReminders(WidgetTester tester) async {
  await tapTab(tester, 'Home');
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('today-reminders')));
}

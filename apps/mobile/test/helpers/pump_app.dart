import 'package:bolofit/app/app.dart';
import 'package:bolofit/core/api/api_client.dart';
import 'package:bolofit/core/auth/token_storage.dart';
import 'package:bolofit/core/config/device_timezone.dart';
import 'package:bolofit/core/config/env.dart';
import 'package:bolofit/features/schedule/data/reminder_scheduler.dart';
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
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);

  api.on('GET /health', 200, {
    'status': 'ok',
    'app': 'BoloFit',
    'version': '0.3.0',
  });

  if (!api.routes.containsKey('GET /days/today')) {
    api.on('GET /days/today', 200, {'data': dayJson()});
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
        // Never touch the real microphone plugin in tests.
        voiceRecorderProvider.overrideWithValue(
          recorder ?? FakeVoiceRecorder(),
        ),
        // Never touch the real notifications plugin in tests.
        reminderSchedulerProvider.overrideWithValue(
          reminders ?? FakeReminderScheduler(),
        ),
      ],
      child: const App(),
    ),
  );
  await tester.pumpAndSettle();
}

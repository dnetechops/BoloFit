import 'dart:convert';
import 'dart:io';

import 'package:bolofit/features/voice_log/domain/pending_log.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';
import 'fixtures.dart';

/// M29: logs said or typed offline wait on the phone, are sent later with
/// said_at, then wait as a draft to check. Nothing is saved until confirmed.
void main() {
  late FakeApi api;
  late MemorySessionStorage storage;
  late MemoryPendingLogStore pending;
  late FakeVoiceRecorder mic;
  final now = DateTime(2026, 12, 15, 23, 59);

  setUp(() {
    api = FakeApi()..on('GET /me', 200, {'data': userJson()});
    storage = MemorySessionStorage(
      token: '1|abc',
      userJson: jsonEncode(userJson()),
    );
    pending = MemoryPendingLogStore();
    mic = FakeVoiceRecorder();
  });

  Future<void> openLog(WidgetTester tester) async {
    await pumpApp(
      tester,
      api: api,
      storage: storage,
      pending: pending,
      recorder: mic,
      now: now,
    );
    await tester.tap(find.text('Log'));
    await tester.pumpAndSettle();
  }

  Future<void> typeAndSend(WidgetTester tester, String text) async {
    await tester.enterText(find.byKey(const Key('log-text')), text);
    await tester.pump();
    await tester.tap(find.byKey(const Key('log-send')));
    await tester.pumpAndSettle();
  }

  Future<void> sendNow(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('pending-send-now')));
    await tester.pumpAndSettle();
  }

  PendingLog stored({
    String text = 'poha for breakfast',
    DateTime? saidAt,
    int userId = 1,
  }) => PendingLog(
    id: 'p1',
    userId: userId,
    saidAt: (saidAt ?? DateTime.utc(2026, 12, 15, 3)).toUtc(),
    timezone: 'Asia/Kolkata',
    text: text,
  );

  testWidgets(
    'typed offline: kept, sent with said_at when back, then reviewed and saved',
    (tester) async {
      await openLog(tester);
      api.offline = true;

      await typeAndSend(tester, 'poha for breakfast');

      expect(find.byKey(const Key('log-offline-notice')), findsOneWidget);
      expect(find.textContaining('Saved on this phone'), findsOneWidget);
      expect(find.text('1 waiting to send'), findsOneWidget);
      expect(pending.logs.single.text, 'poha for breakfast');
      expect(pending.logs.single.saidAt, now.toUtc());
      final box = tester.widget<TextField>(find.byKey(const Key('log-text')));
      expect(
        box.controller!.text,
        isEmpty,
        reason: 'saved, so the box is free',
      );

      // Back online.
      api
        ..offline = false
        ..on('POST /voice-logs', 200, voiceLogJson())
        ..on('POST /voice-logs/7/confirm', 201, confirmedJson());
      await sendNow(tester);

      final body = api.lastBody('POST /voice-logs');
      expect(body['text'], 'poha for breakfast');
      expect(body['timezone'], 'Asia/Kolkata');
      expect(body['said_at'], now.toUtc().toIso8601String());
      expect(find.text('1 ready to check'), findsOneWidget);
      expect(find.byKey(const Key('log-offline-notice')), findsNothing);
      expect(api.calls('POST /voice-logs/7/confirm'), isEmpty);

      await tester.tap(find.text('poha for breakfast'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('log-confirm')), findsOneWidget);
      expect(pending.logs, isEmpty, reason: 'taken out to review');

      await tester.ensureVisible(find.byKey(const Key('log-confirm')));
      await tester.tap(find.byKey(const Key('log-confirm')));
      await tester.pumpAndSettle();
      expect(api.calls('POST /voice-logs/7/confirm'), hasLength(1));
    },
  );

  testWidgets(
    'voice offline: the clip waits (not deleted), then is deleted once sent',
    (tester) async {
      await openLog(tester);
      api.offline = true;

      await tester.tap(find.byKey(const Key('log-mic')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      await tester.tap(find.byKey(const Key('log-mic-stop')));
      await tester.pumpAndSettle();

      final clip = mic.clips.single.path;
      expect(File(clip).existsSync(), isTrue);
      expect(pending.kept, [clip]);
      expect(find.text('Voice note'), findsOneWidget);

      api
        ..offline = false
        ..on('POST /voice-logs', 200, voiceLogJson(transcript: 'poha khaya'));
      await sendNow(tester);

      final form = api.calls('POST /voice-logs').last.data as FormData;
      expect(Map.fromEntries(form.fields), {
        'timezone': 'Asia/Kolkata',
        'said_at': now.toUtc().toIso8601String(),
      });
      expect(File(clip).existsSync(), isFalse, reason: 'audio never stays');
      expect(find.text('1 ready to check'), findsOneWidget);
    },
  );

  testWidgets('a waiting log is sent on app start', (tester) async {
    pending = MemoryPendingLogStore([stored()]);
    api.on('POST /voice-logs', 200, voiceLogJson());
    await openLog(tester);

    expect(api.calls('POST /voice-logs'), hasLength(1));
    expect(
      api.lastBody('POST /voice-logs')['said_at'],
      '2026-12-15T03:00:00.000Z',
    );
    expect(find.text('1 ready to check'), findsOneWidget);
  });

  testWidgets('one the server cannot read goes back in the box to fix', (
    tester,
  ) async {
    pending = MemoryPendingLogStore([stored(text: 'asdf qwer')]);
    api.on('POST /voice-logs', 422, {
      'id': 9,
      'transcript': 'asdf qwer',
      'message': 'Could not understand that. Please edit and retry.',
    });
    await openLog(tester);

    expect(find.text('1 to fix'), findsOneWidget);
    await tester.tap(find.text('asdf qwer'));
    await tester.pumpAndSettle();

    final box = tester.widget<TextField>(find.byKey(const Key('log-text')));
    expect(box.controller!.text, 'asdf qwer');
    expect(
      find.text('Could not understand that. Please edit and retry.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('pending-logs')), findsNothing);
  });

  testWidgets('older than 7 days: not sent, kept to edit', (tester) async {
    pending = MemoryPendingLogStore([
      stored(saidAt: now.subtract(const Duration(days: 8))),
    ]);
    await openLog(tester);

    expect(api.calls('POST /voice-logs'), isEmpty);
    expect(find.text('1 to fix'), findsOneWidget);
    expect(find.textContaining('over 7 days old'), findsOneWidget);
  });

  testWidgets('still offline or server down: stays waiting', (tester) async {
    pending = MemoryPendingLogStore([stored()]);
    api.on('POST /voice-logs', 503, {'message': 'Down'});
    await openLog(tester);

    expect(find.text('1 waiting to send'), findsOneWidget);
    expect(pending.logs.single.isWaiting, isTrue);
  });

  testWidgets('discard removes it', (tester) async {
    pending = MemoryPendingLogStore([stored()]);
    api.offline = true;
    await openLog(tester);

    await tester.tap(find.byKey(const Key('pending-discard-p1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('pending-logs')), findsNothing);
    expect(pending.logs, isEmpty);
  });

  testWidgets('another account\'s leftovers are dropped, never sent', (
    tester,
  ) async {
    pending = MemoryPendingLogStore([stored(userId: 2)]);
    await openLog(tester);

    expect(api.calls('POST /voice-logs'), isEmpty);
    expect(find.byKey(const Key('pending-logs')), findsNothing);
    expect(pending.logs, isEmpty);
  });

  testWidgets('sign-out clears the queue and deletes waiting clips', (
    tester,
  ) async {
    final clip = File(
      '${Directory.systemTemp.createTempSync('pending').path}/p1.m4a',
    )..writeAsBytesSync([1, 2, 3]);
    pending = MemoryPendingLogStore([
      PendingLog(
        id: 'p1',
        userId: 1,
        saidAt: DateTime.utc(2026, 12, 15, 3),
        timezone: 'Asia/Kolkata',
        audioPath: clip.path,
      ),
    ]);
    api
      ..offline = true
      ..on('POST /auth/logout', 204);
    await openLog(tester);
    expect(find.text('1 waiting to send'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('logout')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('logout')));
    await tester.pumpAndSettle();
    final confirm = find.byKey(const Key('logout-confirm'));
    if (confirm.evaluate().isNotEmpty) {
      await tester.tap(confirm);
      await tester.pumpAndSettle();
    }

    expect(pending.logs, isEmpty);
    expect(clip.existsSync(), isFalse);
  });
}

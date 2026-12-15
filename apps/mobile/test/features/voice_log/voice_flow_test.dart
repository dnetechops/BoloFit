import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';
import 'fixtures.dart';

void main() {
  late FakeApi api;
  late MemorySessionStorage storage;
  late FakeVoiceRecorder mic;

  setUp(() {
    api = FakeApi()..on('GET /me', 200, {'data': userJson()});
    storage = MemorySessionStorage(
      token: '1|abc',
      userJson: jsonEncode(userJson()),
    );
    mic = FakeVoiceRecorder();
  });

  Future<void> openLog(WidgetTester tester) async {
    await pumpApp(tester, api: api, storage: storage, recorder: mic);
    await tester.tap(find.text('Log'));
    await tester.pumpAndSettle();
  }

  Future<void> tapMic(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('log-mic')));
    await tester.pump();
    await tester.pump();
  }

  FormData lastUpload() => api.calls('POST /voice-logs').last.data as FormData;

  testWidgets(
    'speak -> stop -> card from the transcript; clip uploaded then deleted',
    (tester) async {
      api.on(
        'POST /voice-logs',
        200,
        voiceLogJson(
          transcript: 'do roti dal aur dahi lunch mein, phir 30 minute walk',
        ),
      );
      await openLog(tester);

      await tapMic(tester);
      expect(mic.calls, ['permission', 'start']);
      expect(find.byKey(const Key('log-mic-stop')), findsOneWidget);
      expect(
        find.byKey(const Key('log-text')),
        findsNothing,
        reason: 'text box hidden while recording',
      );

      // Timer and level meter tick.
      mic.levelStream.add(0.8);
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('0:03'), findsOneWidget);

      await tester.tap(find.byKey(const Key('log-mic-stop')));
      await tester.pumpAndSettle();

      // Upload: the m4a + timezone, multipart.
      final form = lastUpload();
      expect(Map.fromEntries(form.fields), {'timezone': 'Asia/Kolkata'});
      expect(form.files.single.key, 'audio');
      expect(form.files.single.value.filename, 'voice.m4a');
      expect(form.files.single.value.contentType.toString(), 'audio/mp4');

      // Same card as text; the transcript is shown.
      expect(
        find.text('“do roti dal aur dahi lunch mein, phir 30 minute walk”'),
        findsOneWidget,
      );
      expect(find.text('Lunch'), findsOneWidget);
      expect(find.text('walking'), findsOneWidget);

      // Audio never stays on the phone.
      expect(File(mic.clips.single.path).existsSync(), isFalse);
    },
  );

  testWidgets('cancel discards the recording and sends nothing', (
    tester,
  ) async {
    await openLog(tester);
    await tapMic(tester);

    await tester.tap(find.byKey(const Key('log-mic-cancel')));
    await tester.pumpAndSettle();

    expect(mic.calls, ['permission', 'start', 'cancel']);
    expect(api.calls('POST /voice-logs'), isEmpty);
    expect(find.byKey(const Key('log-mic')), findsOneWidget);
  });

  testWidgets('denied mic permission explains and keeps typing available', (
    tester,
  ) async {
    mic.permission = false;
    await openLog(tester);
    await tapMic(tester);
    await tester.pumpAndSettle();

    expect(find.textContaining('Microphone access is off'), findsOneWidget);
    expect(mic.calls, ['permission']);
    expect(find.byKey(const Key('log-text')), findsOneWidget);
  });

  testWidgets('a mic that will not start shows an error', (tester) async {
    mic.failStart = true;
    await openLog(tester);
    await tapMic(tester);
    await tester.pumpAndSettle();

    expect(find.text("Couldn't start the microphone."), findsOneWidget);
  });

  testWidgets('a too-short tap is dropped without uploading', (tester) async {
    mic.clipDuration = const Duration(milliseconds: 300);
    await openLog(tester);
    await tapMic(tester);
    await tester.tap(find.byKey(const Key('log-mic-stop')));
    await tester.pumpAndSettle();

    expect(find.textContaining('too short'), findsOneWidget);
    expect(api.calls('POST /voice-logs'), isEmpty);
    expect(File(mic.clips.single.path).existsSync(), isFalse);
  });

  testWidgets('recording stops and sends by itself at 60 seconds', (
    tester,
  ) async {
    mic.clipDuration = const Duration(seconds: 60);
    api.on('POST /voice-logs', 200, voiceLogJson());
    await openLog(tester);
    await tapMic(tester);

    await tester.pump(const Duration(seconds: 50));
    expect(find.text('Stopping in 10s'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();

    expect(mic.calls.last, 'stop');
    expect(api.calls('POST /voice-logs'), hasLength(1));
    expect(find.byKey(const Key('log-confirm')), findsOneWidget);
  });

  testWidgets('"heard nothing" from the server shows the message', (
    tester,
  ) async {
    api.on('POST /voice-logs', 422, {
      'message': "Couldn't hear that. Try again closer to the mic, or type it.",
      'id': 9,
      'transcript': '',
    });
    await openLog(tester);
    await tapMic(tester);
    await tester.tap(find.byKey(const Key('log-mic-stop')));
    await tester.pumpAndSettle();

    expect(
      find.text("Couldn't hear that. Try again closer to the mic, or type it."),
      findsOneWidget,
    );
    final field = tester.widget<TextField>(find.byKey(const Key('log-text')));
    expect(field.controller!.text, isEmpty);
    expect(File(mic.clips.single.path).existsSync(), isFalse);
  });

  testWidgets(
    'heard but not understood: transcript goes into the box to fix and resend',
    (tester) async {
      api.on('POST /voice-logs', 422, {
        'message': 'Could not understand that. Please edit and retry.',
        'id': 9,
        'transcript': 'too roti and doll',
      });
      await openLog(tester);
      await tapMic(tester);
      await tester.tap(find.byKey(const Key('log-mic-stop')));
      await tester.pumpAndSettle();

      final field = tester.widget<TextField>(find.byKey(const Key('log-text')));
      expect(field.controller!.text, 'too roti and doll');

      api.on('POST /voice-logs', 200, voiceLogJson());
      await tester.enterText(
        find.byKey(const Key('log-text')),
        '2 roti and dal',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('log-send')));
      await tester.pumpAndSettle();
      expect(api.lastBody('POST /voice-logs')['text'], '2 roti and dal');
      expect(find.byKey(const Key('log-confirm')), findsOneWidget);
    },
  );

  testWidgets('a network failure during upload still deletes the clip', (
    tester,
  ) async {
    api.on('POST /voice-logs', 503, {'message': 'Service Unavailable'});
    await openLog(tester);
    await tapMic(tester);
    await tester.tap(find.byKey(const Key('log-mic-stop')));
    await tester.pumpAndSettle();

    expect(find.text('Service Unavailable'), findsOneWidget);
    expect(File(mic.clips.single.path).existsSync(), isFalse);
    expect(find.byKey(const Key('log-mic')), findsOneWidget);
  });
}

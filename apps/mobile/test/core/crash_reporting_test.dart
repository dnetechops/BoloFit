import 'package:bolofit/core/observability/crash_reporting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

void main() {
  test('is off without a DSN: the app just runs', () async {
    var ran = false;
    await runWithCrashReporting(() => ran = true, dsn: '');
    expect(ran, isTrue);
    expect(Sentry.isEnabled, isFalse);
  });

  test('scrubs everything but the error type and stack', () {
    final frame = SentryStackFrame(fileName: 'report_parser.dart', lineNo: 42);
    final event = SentryEvent(
      exceptions: [
        SentryException(
          type: 'FormatException',
          value: 'Bad value "LDL 190 mg/dL"',
          stackTrace: SentryStackTrace(frames: [frame]),
        ),
      ],
      message: SentryMessage('sugar was 240'),
      transaction: '/health/lab/ldl',
      serverName: 'Ashas-iPhone',
      user: SentryUser(id: '7', email: 'asha@example.com'),
      request: SentryRequest(url: 'https://api/x?note=private'),
      breadcrumbs: [Breadcrumb(message: 'opened /health/lab/ldl')],
      contexts: Contexts(device: SentryDevice(name: "Asha's iPhone")),
    );
    final hint = Hint()
      ..attachments.add(SentryAttachment.fromIntList([1], 'shot.png'));

    final out = scrubEvent(event, hint)!;
    final json = out.toJson().toString();

    for (final leak in [
      'LDL 190',
      'sugar',
      'asha@',
      'note=private',
      '/health/lab',
      'Asha',
    ]) {
      expect(json, isNot(contains(leak)), reason: leak);
    }
    expect(out.exceptions!.single.type, 'FormatException');
    expect(out.exceptions!.single.value, redacted);
    expect(out.exceptions!.single.stackTrace!.frames.single.lineNo, 42);
    expect(hint.attachments, isEmpty);
  });

  test('drops breadcrumbs and keeps every collection switch off', () {
    expect(dropBreadcrumb(Breadcrumb(message: 'x'), Hint()), isNull);
    final o = SentryFlutterOptions();
    configureSentry(o, 'https://public@o1.ingest.sentry.io/1');
    expect(o.sendDefaultPii, isFalse);
    expect(o.attachScreenshot, isFalse);
    expect(o.attachViewHierarchy, isFalse);
    expect(o.maxBreadcrumbs, 0);
    expect(o.tracesSampleRate, isNull);
    expect(o.enableUserInteractionBreadcrumbs, isFalse);
    expect(o.enableAutoNativeBreadcrumbs, isFalse);
    expect(o.enableAutoSessionTracking, isFalse);
    expect(o.replay.sessionSampleRate, 0);
    expect(o.replay.onErrorSampleRate, 0);
  });
}

import 'dart:async';

import 'package:sentry_flutter/sentry_flutter.dart';

/// Crash and error reports (M36), off unless built with `--dart-define=SENTRY_DSN=...`.
///
/// Health app rule, same as the API: a report carries the error TYPE, the
/// stack trace, app version and phone model/OS. Never the error message (it
/// can quote a lab value or what was said), screens visited, taps, network
/// calls, screenshots, the user, or a device name. See `scrubEvent`.
const sentryDsn = String.fromEnvironment('SENTRY_DSN');

const redacted = '[redacted]';

Future<void> runWithCrashReporting(
  FutureOr<void> Function() appRunner, {
  String dsn = sentryDsn,
}) async {
  if (dsn.isEmpty) {
    await appRunner();
    return;
  }
  await SentryFlutter.init(
    (options) => configureSentry(options, dsn),
    appRunner: appRunner,
  );
}

void configureSentry(SentryFlutterOptions o, String dsn) {
  o
    ..dsn = dsn
    ..sendDefaultPii = false
    ..attachScreenshot = false
    ..attachViewHierarchy = false
    ..attachThreads = false
    ..maxBreadcrumbs = 0
    ..beforeBreadcrumb = dropBreadcrumb
    ..beforeSend = scrubEvent
    ..tracesSampleRate = null
    ..enableAutoPerformanceTracing = false
    ..enableUserInteractionBreadcrumbs = false
    ..enableUserInteractionTracing = false
    ..enableAutoNativeBreadcrumbs = false
    ..enableAutoSessionTracking = false
    ..reportPackages = false;
  o.replay
    ..sessionSampleRate = 0
    ..onErrorSampleRate = 0;
}

Breadcrumb? dropBreadcrumb(Breadcrumb? breadcrumb, Hint hint) => null;

/// Last stop before anything leaves the phone. Keeps types and stack frames.
SentryEvent? scrubEvent(SentryEvent event, Hint hint) {
  try {
    for (final e in event.exceptions ?? const <SentryException>[]) {
      e.value = redacted;
    }
    if (event.message != null) event.message = SentryMessage(redacted);
    event
      ..request = null
      ..user = null
      // ignore: deprecated_member_use
      ..extra = null
      ..breadcrumbs = null
      ..serverName = null
      ..transaction = null;
    event.contexts.device?.name = null;
    hint.attachments.clear();
    return event;
  } catch (_) {
    return null; // can't be scrubbed: not sent
  }
}

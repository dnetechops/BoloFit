# Crash reporting: Sentry (M36)

Off until a DSN is set. Health app rule: a report carries **the error type, the stack trace, app/OS version and
phone model**. Never the error message, request, user, IP, screens visited, taps or screenshots. This is enforced
in code (`App\Support\SentryScrubber`, `lib/core/observability/crash_reporting.dart`) and tested
(`SentryPrivacyTest`, `crash_reporting_test.dart`). Don't loosen it with Sentry settings: the privacy policy promises it.

## One-time setup (CEO / ops)
1. Create a Sentry org. Pick the **data region** (US or EU) and keep it in the privacy policy. Free "Developer" plan is fine for beta.
2. Create two projects: `bolofit-api` (Laravel) and `bolofit-app` (Flutter).
3. In **each** project: Settings → Security & Privacy → turn on **Data Scrubber**, **Use Default Scrubbers** and
   **Prevent Storing of IP Addresses**. Data retention ≤ 90 days (the policy says so).
4. API: in `apps/api/.env` set `SENTRY_DSN=...`, `SENTRY_ENVIRONMENT=production`, `SENTRY_RELEASE=<git sha>`. Check:
   ```bash
   php artisan sentry:test
   ```
   The test event in Sentry must show no request, no user, and `[redacted]` as the message.
5. App: build with the DSN (not committed):
   ```bash
   flutter build ipa --dart-define=SENTRY_DSN=https://...@....ingest.sentry.io/...
   flutter build appbundle --dart-define=SENTRY_DSN=https://...@....ingest.sentry.io/...
   ```
   Without it the app sends nothing.

## Known gaps
- Release builds' stack traces are readable as long as we don't build with `--obfuscate`. If we start obfuscating,
  upload debug symbols (`sentry_dart_plugin`); that needs a Sentry auth token in CI.
- Native iOS/Android crashes are reported by Sentry's native SDKs (stack + device only); the Dart scrubber
  doesn't see them, which is why the project-level scrubbing in step 3 matters.
- Quebec Law 25 asks for privacy by default; reports are anonymous, but the lawyer review (v0 #22) should confirm
  no in-app opt-out is needed.

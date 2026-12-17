import 'dart:convert';

/// The website's privacy policy, served by the same host as the API:
/// "https://api.example.com/api/v1" -> "https://api.example.com/privacy".
Uri privacyPolicyUrl(String apiBaseUrl) =>
    Uri.parse(apiBaseUrl).replace(path: '/privacy', query: null);

/// "bolofit-export-2026-12-15.json"
String exportFileName(String appName, DateTime now) {
  final slug = appName.toLowerCase().replaceAll(RegExp('[^a-z0-9]+'), '-');
  final d =
      '${now.year}-${now.month.toString().padLeft(2, '0')}-'
      '${now.day.toString().padLeft(2, '0')}';
  return '$slug-export-$d.json';
}

/// Indented, so the file is readable in any text editor.
String prettyJson(Object? data) =>
    const JsonEncoder.withIndent('  ').convert(data);

/// What the in-app privacy screen promises. Must match the website policy.
const privacyPoints = <(String, String)>[
  (
    'Your voice',
    'Audio is sent once to be turned into text, then deleted from your '
        'phone. If you are offline, it waits privately on your phone until it '
        'is sent. We never store recordings.',
  ),
  (
    'What you log',
    'Meals, workouts, water, sleep, reminders and calories you add for '
        'foods are stored so you can see your day. Only you can see them.',
  ),
  (
    'Health data',
    'Read-only: we read activity, heart rate, weight, body fat, sleep and '
        'workouts from Apple Health or Health Connect and never write to it.'
        ' Heart numbers are raw values, not medical advice. Once connected '
        'it also syncs in the background, so Today stays current; signing '
        "out stops it. Turn it off any time in your phone's settings.",
  ),
  (
    'Lab results and vitals',
    'Each is off until you agree. Only you see them, they never go to our AI '
        'provider, and turning them off erases them. Scanned reports are '
        'read on your phone; the photo or PDF is never uploaded.',
  ),
  (
    'Who processes it',
    'Groq (or OpenAI as a backup) turns your words into a log entry. Crash '
        'reports (Sentry) carry no health data. We never sell your data or use '
        'it for ads.',
  ),
  (
    'Your control',
    'Export a copy of everything below, or delete your account and all '
        'its data at once.',
  ),
];

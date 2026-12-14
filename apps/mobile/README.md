# Mobile (Flutter, iOS + Android)

## Run

```bash
flutter pub get
flutter run                                   # emulator/simulator defaults to the local API
flutter run --dart-define=API_BASE_URL=http://192.168.1.20:8000/api/v1   # physical device
```

Created by `infra/scripts/setup.sh` (org `com.dneco`, project `bolofit`). Rename the app in
`config/app.xcconfig` only. Colours: `design/brand/colors/palette.json` → `dart run tool/gen_palette.dart`.

## Core packages

| Need | Package |
|---|---|
| HealthKit + Health Connect | `health` |
| Mic recording (m4a/aac) | `record` |
| Local reminders | `flutter_local_notifications` + `timezone` |
| Push (server nudges) | `firebase_messaging` |
| HTTP | `dio` |
| State | `flutter_riverpod` |
| Secure token storage | `flutter_secure_storage` |
| Routing | `go_router` |

All installed. Also: `package_info_plus` (app name), dev: `flutter_launcher_icons`, `flutter_native_splash`.

## Platform setup checklist

**iOS**
- Xcode → Signing & Capabilities → add **HealthKit** (+ background delivery if needed)
- `Info.plist`: `NSHealthShareUsageDescription`, `NSHealthUpdateUsageDescription`, `NSMicrophoneUsageDescription`

**Android**
- ✅ `minSdk 26`; `MainActivity` extends `FlutterFragmentActivity` (Milestone 1)
- Manifest: Health Connect `<queries>` + only the `android.permission.health.READ_*` permissions you use (Play reviews each one)
- `RECORD_AUDIO`, `POST_NOTIFICATIONS`, `SCHEDULE_EXACT_ALARM`
- Play Console: Health Connect permissions declaration form

## Structure

```
lib/
  app/           app.dart (MaterialApp.router), router.dart, theme.dart, palette.g.dart
  core/          api client, auth, config, widgets
  features/      <feature>/{data,domain,presentation}
    voice_log/   mic button, recorder, confirmation card
    health_sync/ HealthKit/Health Connect read + batch upload
    schedule/    schedule CRUD + local notification scheduler
    dashboard/
    exercises/
```

## Voice log UX contract

1. Hold/tap mic → record (max 60s) → `POST /api/v1/voice-logs` (multipart `audio`, `timezone`)
2. Show transcript + **confirmation card** built from `draft.entries`; ask `draft.unclear` questions inline
3. User edits → `POST /api/v1/voice-logs/{id}/confirm`
4. After confirm: cancel today's matching meal/gym reminder locally

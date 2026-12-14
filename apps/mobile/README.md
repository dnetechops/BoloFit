# Mobile (Flutter, iOS + Android)

## Create the project (one time)

```bash
cd apps/mobile
flutter create --org com.dneco --project-name health_app --platforms ios,android .
```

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

```bash
flutter pub add health record flutter_local_notifications timezone firebase_messaging dio flutter_riverpod flutter_secure_storage go_router
```

## Platform setup checklist

**iOS**
- Xcode → Signing & Capabilities → add **HealthKit** (+ background delivery if needed)
- `Info.plist`: `NSHealthShareUsageDescription`, `NSHealthUpdateUsageDescription`, `NSMicrophoneUsageDescription`

**Android**
- `minSdkVersion 26`; `MainActivity` extends `FlutterFragmentActivity`
- Manifest: Health Connect `<queries>` + only the `android.permission.health.READ_*` permissions you use (Play reviews each one)
- `RECORD_AUDIO`, `POST_NOTIFICATIONS`, `SCHEDULE_EXACT_ALARM`
- Play Console: Health Connect permissions declaration form

## Suggested structure

```
lib/
  core/          api client, auth, config
  features/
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

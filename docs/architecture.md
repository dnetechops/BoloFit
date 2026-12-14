# Architecture

- **apps/api**: Laravel REST API (`/api/v1`), Sanctum auth, MySQL, Redis queues, Groq (speech to text + parsing), FCM push.
- **apps/mobile**: Flutter app. HealthKit and Health Connect via the `health` plugin, local reminders, mic logging.
- **packages/contracts**: the shared contracts. `openapi.yaml` describes the API; `voice-log.schema.json` is the parser output.
- **Rule:** the apps never import from each other. They share only what's in `packages/contracts`.

Record decisions in `docs/adr/NNNN-title.md` (context → decision → consequences).

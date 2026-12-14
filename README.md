# Health App — monorepo

One repo for everything: Laravel API, Flutter app, shared contracts, data, CI.

```
apps/
  api/            Laravel API + admin   (drop-in files — see "First-time setup")
  mobile/         Flutter iOS + Android (see apps/mobile/README.md)
packages/
  contracts/      voice-log.schema.json — single source of truth for the voice parser
data/
  test-utterances.jsonl   50-case eval set for the parser (the quality bar)
  vendor/                 third-party datasets, cloned not committed
docs/
  PRFAQ.md        product narrative — finish before building UI
design/           brand, app icon, splash, store listing (source files)
infra/            docker-compose (MySQL, Redis), setup.sh
.circleci/        setup workflow + path filtering → only changed apps build
```

## First-time setup

```bash
./infra/scripts/setup.sh "<App Name>" com.dneco
```

This installs the **latest Laravel** into `apps/api` and creates the Flutter project in `apps/mobile`, without overwriting any file already here. Full steps: `docs/runbooks/setup.md`.

Brand and store assets: `design/` holds the source files and `apps/mobile/assets/` holds the exports.

**CI:** in CircleCI, turn on **Enable dynamic config using setup workflows** and move your existing store-deploy jobs into `.circleci/continue_config.yml`.

## Voice logging — how it works

```
mic/text ─► POST /api/v1/voice-logs ─► Groq Whisper (audio only) ─► Groq LLM, strict JSON schema
        ─► FoodMatcher (kcal from foods table, unknowns flagged) ─► draft
        ─► confirmation card in app ─► POST /api/v1/voice-logs/{id}/confirm ─► saved + schedules updated
```

Rules: the Groq key stays on the server. The LLM extracts and never calculates calories. Users confirm before anything saves. Audio is deleted once transcribed.

## Build order
1. **Spike:** HealthKit + Health Connect sync on real devices with a real watch.
2. **Voice logging:** get the eval to ≥ 90%, then build the confirmation card.
3. **Schedules + local reminders** (auto-cancel once the user logs).
4. Dashboard, exercise library, manual edit.

## Before changing the parser
Edit `packages/contracts/voice-log.schema.json` or the prompt in `VoiceLogParser.php`, then run `voicelog:eval`. Add every real-world failure you find to `data/test-utterances.jsonl`.

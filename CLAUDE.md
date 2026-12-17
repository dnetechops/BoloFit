# CLAUDE.md — BoloFit monorepo

Health tracking app: log meals, exercise, water and sleep in one spoken/typed sentence (parsed by Groq),
plus steps/sleep from Apple Health / Health Connect and schedule reminders.
"BoloFit" is a working name. Display name lives in ONE value per app:
- API: `APP_NAME` in `apps/api/.env` (default in `config/app.php`) · Mobile: `APP_DISPLAY_NAME` in `apps/mobile/config/app.xcconfig` (iOS + Android launcher; in-app unless `--dart-define=APP_NAME`)

## Layout
- `apps/api` Laravel 13 (PHP 8.3+) · `apps/mobile` Flutter (stable, Dart 3) · `packages/contracts` shared contracts
- `design/` source assets → app-ready exports in `apps/mobile/assets/` (brand guide: `design/brand/README.md`)
- `data/test-utterances.jsonl` parser eval set · `infra/` docker-compose + `setup.sh` · `docs/` PRFAQ, runbooks, ADRs

## Monorepo rules
- `apps/api` and `apps/mobile` never import from each other. They share only `packages/contracts`.
- Contract first: any API change updates `packages/contracts/openapi.yaml` in the same PR.
- Colours: edit `design/brand/colors/palette.json`, then `cd apps/mobile && dart run tool/gen_palette.dart` (test fails on drift).
  Brand rules (kit colours only, teal fills take navy text, coral never text, `BrandIcons`): `design/brand/README.md`.

## Do NOT overwrite or delete (fix in place + explain in the PR)
- `apps/api/config/groq.php`, `apps/api/app/Services/Groq/GroqClient.php`, `apps/api/app/Services/VoiceLog/{VoiceLogParser,FoodMatcher,VoiceLogCommitter}.php`
- `apps/api/app/Console/Commands/{EvalVoiceLogParser,ImportExercises}.php`, `apps/api/app/Models/*.php`, `apps/api/routes/api.php`, `apps/api/app/Http/Controllers/Api/V1/VoiceLogController.php`
- `apps/api/database/migrations/2026_12_08_000001_create_health_core_tables.php`
- `packages/contracts/voice-log.schema.json`, `packages/contracts/openapi.yaml` (additive edits OK); `.circleci/*`, `data/test-utterances.jsonl`

## Backend (apps/api)
- Routes under `/api/v1` (`routes/api.php`, registered in `bootstrap/app.php`). Auth: Sanctum bearer tokens.
- Every endpoint: a Form Request (`app/Http/Requests/Api/V1`) + an API Resource (`app/Http/Resources/Api/V1`). No raw model JSON.
- Business logic in `app/Services/*`. Controllers stay thin. Pest for tests, Pint for style.
- Tests never call Groq: `Http::fake()`. `tests/Pest.php` calls `Http::preventStrayRequests()` for every Feature test.
  Only `php artisan voicelog:eval` hits real Groq (manual, or CI on main). Every Groq call is metered in `groq_calls` (tokens, audio
  secs; no user/content) by `GroqUsageRecorder`; `costs:report` + admin = cost per log (`config/costs.php`). Load test: `docs/runbooks/load-test.md`.
  `LlmGateway` (bound as `GroqClient`): Groq keys → OpenAI on 401/403/429/5xx; `LlmBudget`. Prompt tokens: `docs/runbooks/prompt-tokens.md`.
- Groq key only in `.env`. Never commit secrets. Never log transcripts at info level or above. Sentry (M36, `SENTRY_DSN`): type + stack
  only via `SentryScrubber` / `crash_reporting.dart`; never loosen (`docs/runbooks/sentry.md`).
- App database is MySQL 8.4 (`.env.example`, `config/database.php` default, `infra/docker-compose.yml`). Tests use SQLite
  `:memory:` (`phpunit.xml`), so code must be DB-agnostic or document a MySQL requirement. CI runs `migrate:fresh` on MySQL.
- Rate limiters live in `AppServiceProvider::boot()`: `voice-log` (10/min, 150/day per user), `login` (5/min per
  email+IP, 20/min per IP), `register` (10/h per IP), `waitlist` (5/min, 30/day per IP).
- Responses: API Resources keep Laravel's `{"data": ...}` envelope (only `/health` is flat). Gotcha: always name the `foods` table ("food" is uncountable).
- Web: a single landing page `/` (sells the app; `/intro` 301s to `/#how`) plus `/privacy` and `/terms`. Static Blade
  (`resources/views/site`), self-hosted font, no JS, no session/cookies.
  `POST /waitlist` (`WaitlistService`): no CSRF/session, honeypot + limit, redirects `/?waitlist=…`; `waitlist:export`.
  Admin `/admin` (session + CSRF, `EnsureAdmin`): accounts in `ADMIN_EMAILS` only. Counts + account details, never
  users' logs (`AdminStats`; `/admin/metrics` = `BetaMetrics`, PRFAQ v1 metrics); Foods editor; `/admin/api` = Swagger UI over `openapi.yaml`.
  Legal details come from `config/legal.php` (`LEGAL_*` in `.env`); unset ones render as "[to confirm]".
  Laws covered: India DPDP, Canada PIPEDA + Quebec Law 25, US state health-data laws (`/consumer-health-privacy`).
- Users only ever see their own data: scope by `$request->user()`, never by an id from the request.
- Timezones: run input through `TimezoneNormalizer` (legacy aliases → canonical) and validate with
  `App\Rules\IanaTimezone`. Don't use Laravel's `timezone` rule: it rejects zones phones report.
- Voice log: LLM extracts, `FoodMatcher` adds kcal (unknown = null, never guessed; `FoodSearch`: spelling variants, near misses only a
  tap-to-accept `suggestion`; units via `Portions`, unsized = null; then the user's own `/my-foods` via `PersonalFoodMatcher`). Confirm: `VoiceLogConfirmer`
  (row lock → once, 409 after) + `DraftReconciler` (recomputes kcal, local `logged_at` → UTC via `voice_logs.timezone`). Store times in UTC;
  `DayService` converts the user's local day. Seed foods: `db:seed` (`FoodSeeder`, then `UsdaFoodSeeder`).
- Health sync (`POST /health-sync/{daily-metrics,workouts,sleep,body}`, `HealthSyncService`): read-only, idempotent.
  Keys: daily_metrics (user, day, source); workouts/sleep (user, source, external_id); body → body_measurements (typed
  wins). Heart: busiest source, never mixed (`mergeMetrics`; HRV SDNN≠RMSSD). Bind `day` as a Carbon. Night = day it ends.
- Today = `GET /dashboard/today`; Week = `GET /weeks/{date}` (Mon–Sun + averages); + Day: `NutrientTotals` (micros, and `macros`
  P/C/F scaled to the food's kcal by `NutrientCatalog::scaleMacros`; unknown never guessed). Synced sleep wins
  (`DashboardService::pickNight`); a logged workout also synced counts once (`WorkoutMatcher`).
- Edits: `PATCH`/`DELETE /{meals,exercises,water,sleep}/{id}` via `EntryEditor` (`app/Services/Diary`). Meal kcal is
  recomputed by `FoodMatcher`; synced workouts/sleep are read-only (409 `synced_entry_read_only`). Entry JSON shapes
  live in `{Meal,Exercise,Water,Sleep}EntryResource::shape()`, shared by Day and Dashboard.
- `AccountService`: `GET /me/export` (10/h), `DELETE /me` (password, cascade, 5/min). `CalorieTarget`: own goal, else maintenance (none <18).
- Health profile (`app/Services/HealthProfile`): weight/waist history (`body_measurements`, metric, 1/day, newest
  weight mirrors `users.weight_kg`). Lab results and vitals (`VitalService`) each need their own consent
  (`HealthConsentService` purpose `lab_results`|`vitals`, 403 `health_consent_required`); withdrawing erases them. `BiomarkerCatalog` has units only, NEVER normal ranges or
  advice (not a medical device): compare only with the report's own range. Labs never go to Groq, admin or logs. `GET /biomarkers/{m}/foods`:
  USDA micronutrients (`usda_foods.php`: reviewed map, unfortified; dishes: `dish_recipes.php` → `DishRecipes`), info only.
- Audio MIME is sniffed (Android m4a = `video/mp4`; `StoreVoiceLogRequest::AUDIO_TYPES`, fixtures in
  `tests/fixtures/audio`). Whisper silence phrases ("Thank you.") = heard nothing (`TranscriptFilter`).

## Mobile (apps/mobile)
- `flutter_riverpod` state, `go_router` routing, `dio` HTTP, `flutter_secure_storage` token. Lints: `flutter_lints`, zero issues.
  Material comes from `package:material_ui/material_ui.dart` (Flutter 3.50+).
- Feature-first `lib/features/<f>/{data,domain,presentation}`, no logic in widgets; shared `lib/core/*`; shell `lib/app/`.
- All HTTP through `core/api/api_client.dart`; repos throw only `ApiException`. Tests: `FakeApi` + `pumpApp` (`test/helpers/`).
- Session: `core/auth/session_controller.dart` owns token + cached user. Any 401 signs out. Router redirects from `SessionState`.
  Tabs (M31, paths only via `Routes`): Home `/today` (+ `/today/week`, bell → Reminders `/profile/reminders`), Nutrition
  `/log` (Log + today by slot + My foods), Health `/health`, Profile. No Community. Tests: `tapTab`, `openWeek`, `openReminders`.
- Today + Week (`features/history`) edit entries in sheets (`entry_editors.dart`) via `EntryEditController`; every
  write invalidates `todayProvider` + `invalidateHistory(ref)` (also logs, health sync). Synced workouts are read-only.
- Health tab (`features/health_profile`): weight (kg/lb by region), labs behind `ConsentSheet`, vitals tap → `VitalScreen` (30d/90d/1y, avg/min/max, no ranges). Scan: photo
  → ML Kit, or PDF (picked, or "Open with"/Share via native `incoming_file` channel → `AppShell`) → pdfrx text (`pdf_lines.dart`;
  OCR if image-only; password never stored); on the phone, file deleted → `report_parser.dart` → user checks every value.
- Profile → Privacy & data (`features/account`): `privacyPoints` (must match the website), export, delete account;
  share sheet + browser behind `DeviceActions` (fake in `pumpApp`). Calorie goal field: empty = estimate (`kcalDisclaimer`).
- Nutrition tab (Log): card edits via `LogController`; usual-meal chips (`GET /meals/frequent`, `FrequentMeals`: own meals ≥2× in 30 d) make a
  draft with no Groq (`origin: repeat`). After a confirm, invalidate `todayProvider`, `frequentMealsProvider`, history (+ schedules if changed).
- Reminders are local (API stores schedules, phone fires them). `ScheduleController` re-plans ALL after every change or
  `todayProvider` update (`planReminders`, pure, ≤60 for iOS's 64) via `ReminderScheduler` (inexact; ask permission only
  when one is turned on; sign-out cancels all). Smart skip (`smart_skip.dart`): repeats start tomorrow, today's are
  one-offs (id x8) dropped once done (meal slot/workout/water). Tests: `FakeReminderScheduler`, clock 23:59 (`pumpApp`).
- Health: `HealthSource` (`health_sync/data`) wraps the `health` plugin, READ only (activity, heart, weight/body fat,
  sleep, workouts; vitals only once consented, `HealthSyncMark.vitals`; manifest + Info.plist must match). `HealthSyncController` syncs on open, resume (5-min
  throttle), pull-to-refresh and `workmanager` hourly (`background_sync.dart`, same `HealthSyncRunner`; sign-out cancels).
  Tests get `FakeHealthSource` + `MemoryHealthSyncStore` from `pumpApp`. Today reads `todayProvider` (dashboard).
- Voice: `VoiceRecorder` (`record`: AAC m4a, mono 16 kHz, 64 kbps, max 60 s); tests: `FakeVoiceRecorder` (`pumpApp`).
  Delete the clip after upload, success or failure. Audio is never stored, here or on the API.
  Offline (M29): on `NetworkException` the log goes to `OfflineQueue` (`PendingLogStore`, app-private; clip deleted once
  sent; sign-out clears), sent later with `said_at`, then a draft to review. Tests: `MemoryPendingLogStore`, `api.offline`.
- Forms: 422s via `errorText` + `serverFieldError()`, never `forceErrorText`. `--dart-define`: `API_BASE_URL`, `APP_NAME`.
- Icons/splash: replace PNGs in `assets/branding/`, run `dart run flutter_launcher_icons` + `flutter_native_splash:create`,
  then revert any `project.pbxproj` change (the tool clobbers a Swift asset-symbol setting).

## Checks (run before every commit)
```bash
cd apps/api && composer audit --locked && ./vendor/bin/pint --test && ./vendor/bin/pest
cd apps/mobile && flutter analyze && flutter test
```
MySQL migration check: `docker compose -f infra/docker-compose.yml up -d mysql`, then `php artisan migrate:fresh --seed` in `apps/api` (`.env` already points at it).

## Process
- Work in milestones. One branch per milestone: `feat/m<N>-<slug>`. Conventional commits.
- After each milestone: run checks, commit, push, open a PR, then STOP for review. Don't batch milestones.
- PR description: what changed, how to test locally, screenshots/GIF for UI, known gaps.
- Stop and ask before: adding a paid service, changing bundle IDs (`com.dneco.bolofit`) or signing, touching
  store-deploy jobs in CircleCI, changing the voice-log JSON schema, or deleting anything.
- If a step needs network access or a tool we lack (Xcode, emulator), say so and give the exact command.
- Update this file whenever a convention changes. Keep it under 120 lines.

# Local setup

1. `./infra/scripts/setup.sh "BoloFit" com.dneco` (one time; skips apps that already exist).
2. API: `cd apps/api && composer install && cp .env.example .env && php artisan key:generate`.
3. Database (MySQL 8.4): `docker compose -f infra/docker-compose.yml up -d mysql`. `.env.example` already points at it
   (`DB_CONNECTION=mysql`, `DB_HOST=127.0.0.1`, `DB_DATABASE=health`, `DB_USERNAME=root`, `DB_PASSWORD=secret`).
   Production: same driver, own credentials in the server's `.env`. Tests alone use SQLite `:memory:` (`phpunit.xml`).
4. Set `GROQ_API_KEY` in `apps/api/.env` (only needed for real parsing and `voicelog:eval`).
5. `php artisan migrate --seed` (loads the starter food list) then `php artisan serve` → `GET http://localhost:8000/api/v1/health`.
6. Already wired (Milestone 1): `HasApiTokens` + health relations on `App\Models\User`, and the
   `voice-log` rate limiter in `AppServiceProvider::boot()`.
7. Import exercises:
   - `git clone --depth 1 https://github.com/yuhonas/free-exercise-db data/vendor/free-exercise-db`
   - `php artisan exercises:import`
8. Check the parser with `php artisan voicelog:eval`.
9. Mobile: `cd apps/mobile && flutter pub get && flutter run` (see `apps/mobile/README.md`).
10. Voice uploads: PHP's default `upload_max_filesize` is 2M. App clips are ≤ ~0.5 MB (60 s, 64 kbps), but on servers
    set `upload_max_filesize = 12M` and `post_max_size = 12M` so the API's own 10 MB limit is what applies.
11. Voice on a device: the first mic tap asks for permission (iOS `NSMicrophoneUsageDescription`, Android `RECORD_AUDIO`).
    Simulators/emulators need a host mic: iOS Simulator uses the Mac's; Android emulator → Extended controls →
    Microphone → "Virtual microphone uses host audio input".
12. Reminders on a device: turning on the first reminder asks for notification permission (Android 13+, iOS).
    Quick check: add a reminder 2 minutes ahead, background the app, wait. Android fires inexactly (can be a few
    minutes late under Doze). After a reboot, Android reschedules via the plugin's boot receiver; open the app once
    after install. Notifications don't exist on the web build (it schedules nothing).
13. Health data on a device (read-only):
    - iPhone: HealthKit must be enabled for the App ID `com.dneco.bolofit` in the Apple Developer portal
      (Certificates, IDs & Profiles → Identifiers → HealthKit), then refresh the provisioning profile. The app ships
      `Runner.entitlements` with HealthKit. Simulator: open the Health app and add some steps/sleep by hand.
    - Android: Android 14+ has Health Connect built in; Android 13 and lower needs the Health Connect app (the
      Today screen offers the install). Emulator: install Health Connect from the Play Store image, add data in it.
    - Today → "Connect" → allow. The first sync reads 7 days; later syncs run on app open/resume and pull-to-refresh.

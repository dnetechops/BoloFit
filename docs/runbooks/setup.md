# Local setup

1. `./infra/scripts/setup.sh "BoloFit" com.dneco` (one time; skips apps that already exist).
2. API: `cd apps/api && composer install && cp .env.example .env && php artisan key:generate`.
3. Database:
   - SQLite (default): `touch database/database.sqlite`.
   - MySQL: `docker compose -f infra/docker-compose.yml up -d`, then in `apps/api/.env` set
     `DB_CONNECTION=mysql`, `DB_HOST=127.0.0.1`, `DB_DATABASE=health`, `DB_USERNAME=root`, `DB_PASSWORD=secret`.
4. Set `GROQ_API_KEY` in `apps/api/.env` (only needed for real parsing and `voicelog:eval`).
5. `php artisan migrate --seed` (loads the starter food list) then `php artisan serve` → `GET http://localhost:8000/api/v1/health`.
6. Already wired (Milestone 1): `HasApiTokens` + health relations on `App\Models\User`, and the
   `voice-log` rate limiter in `AppServiceProvider::boot()`.
7. Import exercises:
   - `git clone --depth 1 https://github.com/yuhonas/free-exercise-db data/vendor/free-exercise-db`
   - `php artisan exercises:import`
8. Check the parser with `php artisan voicelog:eval`.
9. Mobile: `cd apps/mobile && flutter pub get && flutter run` (see `apps/mobile/README.md`).

# Local setup

1. `./infra/scripts/setup.sh "<App Name>" com.dneco`
2. `docker compose -f infra/docker-compose.yml up -d`
3. In `apps/api/.env`, set `DB_HOST=127.0.0.1`, `DB_DATABASE=health`, `DB_PASSWORD=secret` and `GROQ_API_KEY`.
4. Run `cd apps/api && php artisan migrate`.
5. Add these to `App\Models\User` (plus `use HasApiTokens;`):

```php
public function voiceLogs()       { return $this->hasMany(VoiceLog::class); }
public function mealEntries()     { return $this->hasMany(MealEntry::class); }
public function exerciseEntries() { return $this->hasMany(ExerciseEntry::class); }
public function waterEntries()    { return $this->hasMany(WaterEntry::class); }
public function sleepEntries()    { return $this->hasMany(SleepEntry::class); }
public function schedules()       { return $this->hasMany(Schedule::class); }
public function dailyMetrics()    { return $this->hasMany(DailyMetric::class); }
```

6. Register the `voice-log` rate limiter in `AppServiceProvider::boot()` (snippet in `routes/api.php`).
7. Import exercises:
   - `git clone --depth 1 https://github.com/yuhonas/free-exercise-db data/vendor/free-exercise-db`
   - `php artisan exercises:import`
8. Check the parser with `php artisan voicelog:eval`.

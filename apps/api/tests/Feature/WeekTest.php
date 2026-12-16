<?php

use App\Models\User;
use Carbon\CarbonImmutable;

beforeEach(function () {
    // Tuesday 15 Dec 2026, 10:00 in India. The week is Mon 14 - Sun 20.
    $this->travelTo(CarbonImmutable::parse('2026-12-15T10:00:00+05:30'));
    $this->user = User::factory()->create(['timezone' => 'Asia/Kolkata', 'daily_water_goal_ml' => 2500, 'daily_step_goal' => 8000]);
    $this->withToken($this->user->createToken('phone')->plainTextToken);
});

it('returns an empty week without errors', function () {
    $this->getJson('/api/v1/weeks/today')->assertOk()
        ->assertJsonPath('data.start', '2026-12-14')
        ->assertJsonPath('data.end', '2026-12-20')
        ->assertJsonPath('data.is_current', true)
        ->assertJsonPath('data.step_goal', 8000)
        ->assertJsonCount(7, 'data.days')
        ->assertJsonPath('data.days.*.date', ['2026-12-14', '2026-12-15', '2026-12-16', '2026-12-17', '2026-12-18', '2026-12-19', '2026-12-20'])
        ->assertJsonPath('data.days.*.future', [false, false, true, true, true, true, true])
        ->assertJsonPath('data.days.0.steps', null)
        ->assertJsonPath('data.days.0.sleep_hours', null)
        ->assertJsonPath('data.averages', ['kcal_in' => null, 'water_ml' => null, 'steps' => null, 'sleep_hours' => null, 'exercise_min' => null, 'distance_km' => null, 'resting_hr' => null]);
});

it('buckets entries by local day and averages only days with data', function () {
    $u = $this->user;
    // Mon 14 Dec 23:30 IST is 18:00 UTC: counts on Monday, not Tuesday.
    $u->mealEntries()->create(['meal_slot' => 'dinner', 'logged_at' => '2026-12-14 18:00:00', 'kcal_total' => 600, 'kcal_incomplete' => true]);
    $u->mealEntries()->create(['meal_slot' => 'lunch', 'logged_at' => '2026-12-14 07:00:00', 'kcal_total' => 400, 'kcal_incomplete' => false]);
    $u->mealEntries()->create(['meal_slot' => 'breakfast', 'logged_at' => '2026-12-15 03:00:00', 'kcal_total' => 300, 'kcal_incomplete' => false]);
    // Sun 13 Dec 23:00 IST: last week.
    $u->mealEntries()->create(['meal_slot' => 'dinner', 'logged_at' => '2026-12-13 17:30:00', 'kcal_total' => 999, 'kcal_incomplete' => false]);
    $u->waterEntries()->create(['ml' => 500, 'logged_at' => '2026-12-14 05:00:00']);
    $u->waterEntries()->create(['ml' => 250, 'logged_at' => '2026-12-14 09:00:00']);
    $u->exerciseEntries()->create(['name' => 'Walk', 'logged_at' => '2026-12-15 01:00:00', 'duration_min' => 30]);
    // Monday's night: voice said 6 h, the watch synced 7.5 h. The watch wins, as on Today.
    $u->sleepEntries()->create(['hours' => 6, 'logged_at' => '2026-12-14 02:00:00', 'source' => 'manual']);
    $u->sleepEntries()->create(['hours' => 7.5, 'logged_at' => '2026-12-14 01:30:00', 'source' => 'healthkit', 'external_id' => 'n1']);
    $u->sleepEntries()->create(['hours' => 6.5, 'logged_at' => '2026-12-15 01:00:00', 'source' => 'manual']);
    $u->dailyMetrics()->create(['day' => CarbonImmutable::parse('2026-12-14'), 'source' => 'healthkit', 'steps' => 9000, 'active_kcal' => 320.4]);
    $u->dailyMetrics()->create(['day' => CarbonImmutable::parse('2026-12-15'), 'source' => 'healthkit', 'steps' => 3000]);
    $u->dailyMetrics()->create(['day' => CarbonImmutable::parse('2026-12-15'), 'source' => 'health_connect', 'steps' => 4000]);

    $this->getJson('/api/v1/weeks/2026-12-17')->assertOk()
        ->assertJsonPath('data.start', '2026-12-14')
        ->assertJsonPath('data.days.0.kcal_in', 1000)
        ->assertJsonPath('data.days.0.kcal_incomplete', true)
        ->assertJsonPath('data.days.0.meals', 2)
        ->assertJsonPath('data.days.0.water_ml', 750)
        ->assertJsonPath('data.days.0.sleep_hours', 7.5)
        ->assertJsonPath('data.days.0.steps', 9000)
        ->assertJsonPath('data.days.0.active_kcal', 320)
        ->assertJsonPath('data.days.1.kcal_in', 300)
        ->assertJsonPath('data.days.1.exercise_min', 30)
        ->assertJsonPath('data.days.1.sleep_hours', 6.5)
        ->assertJsonPath('data.days.1.steps', 4000)
        ->assertJsonPath('data.days.2.kcal_in', 0)
        ->assertJsonPath('data.averages.kcal_in', 650)
        ->assertJsonPath('data.averages.water_ml', 750)
        ->assertJsonPath('data.averages.steps', 6500)
        ->assertJsonPath('data.averages.sleep_hours', 7)
        ->assertJsonPath('data.averages.exercise_min', 30);
});

it('shows a past week', function () {
    $this->user->mealEntries()->create(['meal_slot' => 'dinner', 'logged_at' => '2026-12-13 17:30:00', 'kcal_total' => 999, 'kcal_incomplete' => false]);

    $this->getJson('/api/v1/weeks/2026-12-07')->assertOk()
        ->assertJsonPath('data.start', '2026-12-07')
        ->assertJsonPath('data.is_current', false)
        ->assertJsonPath('data.days.6.date', '2026-12-13')
        ->assertJsonPath('data.days.6.kcal_in', 999)
        ->assertJsonPath('data.days.*.future', array_fill(0, 7, false));
});

it('only counts my own entries', function () {
    $other = User::factory()->create(['timezone' => 'Asia/Kolkata']);
    $other->waterEntries()->create(['ml' => 999, 'logged_at' => now()]);

    $this->getJson('/api/v1/weeks/today')->assertOk()->assertJsonPath('data.days.1.water_ml', 0);
});

it('rejects a bad date', function (string $date) {
    $this->getJson("/api/v1/weeks/{$date}")->assertUnprocessable()->assertJsonValidationErrors('date');
})->with(['2026-13-01', 'yesterday', '1999-12-31']);

it('requires a token', function () {
    $this->app['auth']->forgetGuards();
    $this->withHeaders(['Authorization' => ''])->getJson('/api/v1/weeks/today')->assertUnauthorized();
});

it('gives the day view the same sleep total as the week', function () {
    $this->user->sleepEntries()->create(['hours' => 6, 'logged_at' => '2026-12-14 02:00:00', 'source' => 'manual']);
    $this->user->sleepEntries()->create(['hours' => 7.5, 'logged_at' => '2026-12-14 01:30:00', 'source' => 'healthkit', 'external_id' => 'n1']);

    $this->getJson('/api/v1/days/2026-12-14')->assertOk()
        ->assertJsonPath('data.totals.sleep_hours', 7.5)
        ->assertJsonCount(2, 'data.sleep');
});

<?php

use App\Models\User;
use Carbon\CarbonImmutable;

beforeEach(function () {
    // Tuesday 15 Dec 2026, 10:00 in India.
    $this->travelTo(CarbonImmutable::parse('2026-12-15T10:00:00+05:30'));
    $this->user = User::factory()->create([
        'timezone' => 'Asia/Kolkata', 'daily_step_goal' => 8000, 'daily_water_goal_ml' => 2500,
    ]);
    $this->withToken($this->user->createToken('phone')->plainTextToken);
});

it('returns an empty day without errors', function () {
    $this->getJson('/api/v1/dashboard/today')->assertOk()
        ->assertJsonPath('data.date', '2026-12-15')
        ->assertJsonPath('data.timezone', 'Asia/Kolkata')
        ->assertJsonPath('data.steps', null)
        ->assertJsonPath('data.step_goal', 8000)
        ->assertJsonPath('data.active_kcal', null)
        ->assertJsonPath('data.kcal_in', 0)
        ->assertJsonPath('data.water_goal_ml', 2500)
        ->assertJsonPath('data.sleep', null)
        ->assertJsonPath('data.meals_by_slot', [])
        ->assertJsonPath('data.exercises', [])
        ->assertJsonPath('data.next_reminder', null)
        ->assertJsonPath('data.health_synced_at', null);
});

it('combines synced health data with what was logged by voice', function () {
    $u = $this->user;
    $u->dailyMetrics()->create(['day' => CarbonImmutable::parse('2026-12-15'), 'source' => 'healthkit', 'steps' => 5400, 'active_kcal' => 210.4]);
    $u->dailyMetrics()->create(['day' => CarbonImmutable::parse('2026-12-14'), 'source' => 'healthkit', 'steps' => 99999]);

    $breakfast = $u->mealEntries()->create(['meal_slot' => 'breakfast', 'logged_at' => '2026-12-15 02:30:00', 'kcal_total' => 300, 'kcal_incomplete' => false]);
    $breakfast->items()->create(['name' => 'Poha', 'qty' => 1, 'unit' => 'plate', 'kcal' => 300]);
    $lunch = $u->mealEntries()->create(['meal_slot' => 'lunch', 'logged_at' => '2026-12-15 04:00:00', 'kcal_total' => 240, 'kcal_incomplete' => true]);
    $lunch->items()->create(['name' => 'Mystery curry', 'qty' => 1, 'unit' => null, 'kcal' => null]);
    $lunch->items()->create(['name' => 'Roti', 'qty' => 2, 'unit' => 'piece', 'kcal' => 240]);

    $u->exerciseEntries()->create(['name' => 'Walk', 'logged_at' => '2026-12-15 03:00:00', 'duration_min' => 30, 'source' => 'voice']);
    $u->exerciseEntries()->create(['name' => 'Running', 'logged_at' => '2026-12-15 01:00:00', 'duration_min' => 35.5, 'source' => 'healthkit', 'external_id' => 'x']);
    $u->waterEntries()->create(['ml' => 500, 'logged_at' => '2026-12-15 03:30:00']);

    $this->getJson('/api/v1/dashboard/today')->assertOk()
        ->assertJsonPath('data.steps', 5400)
        ->assertJsonPath('data.active_kcal', 210)
        ->assertJsonPath('data.kcal_in', 540)
        ->assertJsonPath('data.kcal_incomplete', true)
        ->assertJsonPath('data.water_ml', 500)
        ->assertJsonPath('data.meals_by_slot.*.slot', ['breakfast', 'lunch'])
        ->assertJsonPath('data.meals_by_slot.1.kcal_total', 240)
        ->assertJsonPath('data.meals_by_slot.1.kcal_incomplete', true)
        ->assertJsonPath('data.meals_by_slot.1.meals.0.items.*.name', ['Mystery curry', 'Roti'])
        ->assertJsonPath('data.exercises.*.name', ['Running', 'Walk'])
        ->assertJsonPath('data.exercises.*.source', ['healthkit', 'voice'])
        ->assertJsonPath('data.exercises.0.logged_at', '2026-12-15T06:30:00+05:30');
});

it('shows last night from the phone, ignoring a voice log of the same night', function () {
    $this->user->sleepEntries()->create(['hours' => 7, 'logged_at' => '2026-12-15 02:00:00', 'source' => 'manual']);
    $this->user->sleepEntries()->create([
        'hours' => 6.75, 'started_at' => '2026-12-14 17:45:00', 'logged_at' => '2026-12-15 01:15:00',
        'source' => 'healthkit', 'external_id' => 'n1',
    ]);
    // Ended yesterday: not "last night".
    $this->user->sleepEntries()->create(['hours' => 9, 'logged_at' => '2026-12-14 01:00:00', 'source' => 'healthkit', 'external_id' => 'n0']);

    $this->getJson('/api/v1/dashboard/today')->assertOk()
        ->assertJsonPath('data.sleep.hours', 6.75)
        ->assertJsonPath('data.sleep.source', 'healthkit')
        ->assertJsonPath('data.sleep.started_at', '2026-12-14T23:15:00+05:30')
        ->assertJsonPath('data.sleep.ended_at', '2026-12-15T06:45:00+05:30');
});

it('falls back to a voice-logged night when nothing was synced', function () {
    $this->user->sleepEntries()->create(['hours' => 7, 'logged_at' => '2026-12-15 02:00:00']);

    $this->getJson('/api/v1/dashboard/today')->assertOk()
        ->assertJsonPath('data.sleep.hours', 7)
        ->assertJsonPath('data.sleep.source', 'manual')
        ->assertJsonPath('data.sleep.started_at', null);
});

it('names the next reminder in the user timezone', function () {
    $s = fn (array $o) => $this->user->schedules()->create(array_merge(['type' => 'meal', 'label' => 'x', 'days' => ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'], 'active' => true], $o));
    $s(['label' => 'Breakfast', 'time' => '08:00']);                      // passed today
    $s(['label' => 'Gym', 'type' => 'gym', 'time' => '11:00', 'days' => ['wed']]); // tomorrow
    $s(['label' => 'Lunch', 'time' => '13:00', 'active' => false]);       // off
    $s(['label' => 'Water', 'type' => 'water', 'time' => null]);           // no time
    $s(['label' => 'Dinner', 'time' => '20:30']);                          // tonight: next

    $this->getJson('/api/v1/dashboard/today')->assertOk()
        ->assertJsonPath('data.next_reminder.label', 'Dinner')
        ->assertJsonPath('data.next_reminder.type', 'meal')
        ->assertJsonPath('data.next_reminder.at', '2026-12-15T20:30:00+05:30');
});

it('rolls the next reminder over to another day', function () {
    $this->user->schedules()->create(['type' => 'gym', 'label' => 'Gym', 'time' => '07:00', 'days' => ['tue', 'fri'], 'active' => true]);

    $this->getJson('/api/v1/dashboard/today')->assertOk()
        ->assertJsonPath('data.next_reminder.at', '2026-12-18T07:00:00+05:30');
});

it('reports when health data last synced', function () {
    $this->postJson('/api/v1/health-sync/daily-metrics', ['source' => 'healthkit', 'metrics' => [['day' => '2026-12-15', 'steps' => 10]]])->assertOk();

    $this->getJson('/api/v1/dashboard/today')->assertOk()
        ->assertJsonPath('data.steps', 10)
        ->assertJsonPath('data.health_synced_at', '2026-12-15T10:00:00+05:30');
});

it('only shows my data on the dashboard', function () {
    $other = User::factory()->create(['timezone' => 'Asia/Kolkata']);
    $other->dailyMetrics()->create(['day' => CarbonImmutable::parse('2026-12-15'), 'source' => 'healthkit', 'steps' => 777]);
    $other->schedules()->create(['type' => 'meal', 'label' => 'Theirs', 'time' => '20:00', 'days' => ['tue'], 'active' => true]);

    $this->getJson('/api/v1/dashboard/today')->assertOk()
        ->assertJsonPath('data.steps', null)
        ->assertJsonPath('data.next_reminder', null);
});

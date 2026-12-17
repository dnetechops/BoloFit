<?php

use App\Enums\ActivityLevel;
use App\Enums\Sex;
use App\Models\User;
use App\Services\Profile\CalorieTarget;
use Carbon\CarbonImmutable;

beforeEach(function () {
    $this->travelTo(CarbonImmutable::parse('2026-12-17T10:00:00+05:30'));
    $this->user = User::factory()->create(['timezone' => 'Asia/Kolkata']);
    $this->withToken($this->user->createToken('phone')->plainTextToken);
});

it('estimates with Mifflin-St Jeor x activity, rounded to 50', function () {
    expect(CalorieTarget::estimate(80, 180, 30, Sex::Male, ActivityLevel::Moderate))->toBe(2750)
        ->and(CalorieTarget::estimate(60, 165, 30, Sex::Female, ActivityLevel::Sedentary))->toBe(1600)
        // Other / not given: the midpoint of the two constants.
        ->and(CalorieTarget::estimate(70, 170, 40, null, ActivityLevel::Light))->toBe(2050);
});

it('GET /me carries the estimate once weight, height and date of birth are known', function () {
    $this->getJson('/api/v1/me')->assertOk()
        ->assertJsonPath('data.kcal_target.value', null)
        ->assertJsonPath('data.kcal_target.missing', ['weight_kg', 'height_cm', 'date_of_birth']);

    $this->patchJson('/api/v1/me', [
        'weight_kg' => 80, 'height_cm' => 180, 'date_of_birth' => '1996-06-01',
        'sex' => 'male', 'activity_level' => 'moderate',
    ])->assertOk()
        ->assertJsonPath('data.activity_level', 'moderate')
        ->assertJsonPath('data.kcal_target', [
            'value' => 2750, 'custom' => false, 'suggested' => 2750,
            'activity_level' => 'moderate', 'missing' => [],
        ]);
});

it('a goal the user types wins; clearing it goes back to the estimate', function () {
    $this->patchJson('/api/v1/me', [
        'weight_kg' => 60, 'height_cm' => 165, 'date_of_birth' => '1996-06-01', 'sex' => 'female',
    ])->assertOk()->assertJsonPath('data.kcal_target.value', 1600);

    $this->patchJson('/api/v1/me', ['daily_kcal_goal' => 1800])->assertOk()
        ->assertJsonPath('data.daily_kcal_goal', 1800)
        ->assertJsonPath('data.kcal_target.value', 1800)
        ->assertJsonPath('data.kcal_target.custom', true)
        ->assertJsonPath('data.kcal_target.suggested', 1600);

    $this->getJson('/api/v1/dashboard/today')->assertOk()->assertJsonPath('data.kcal_goal', 1800);
    $this->getJson('/api/v1/weeks/2026-12-17')->assertOk()->assertJsonPath('data.kcal_goal', 1800);

    $this->patchJson('/api/v1/me', ['daily_kcal_goal' => null])->assertOk()
        ->assertJsonPath('data.kcal_target.value', 1600)
        ->assertJsonPath('data.kcal_target.custom', false);
});

it('gives no estimate under 18, but a typed goal still counts', function () {
    $this->patchJson('/api/v1/me', ['weight_kg' => 55, 'height_cm' => 160, 'date_of_birth' => '2010-01-01'])
        ->assertOk()
        ->assertJsonPath('data.kcal_target.suggested', null)
        ->assertJsonPath('data.kcal_target.missing', ['adult']);
});

it('rejects typos and unknown activity levels', function () {
    $this->patchJson('/api/v1/me', ['daily_kcal_goal' => 20000, 'activity_level' => 'couch'])
        ->assertUnprocessable()
        ->assertJsonValidationErrors(['daily_kcal_goal', 'activity_level']);
});

it('the week summary counts the days so far, plainly', function () {
    $this->user->mealEntries()->create(['meal_slot' => 'lunch', 'logged_at' => CarbonImmutable::parse('2026-12-15T13:00:00+05:30')->utc(), 'kcal_total' => 600]);
    $this->user->exerciseEntries()->create(['name' => 'walk', 'logged_at' => CarbonImmutable::parse('2026-12-16T07:00:00+05:30')->utc(), 'duration_min' => 30, 'source' => 'voice']);

    $this->getJson('/api/v1/weeks/2026-12-17')->assertOk()
        ->assertJsonPath('data.summary', [
            'days_so_far' => 4, 'days_with_meals' => 1, 'days_with_exercise' => 1,
            'exercise_min_total' => 30, 'steps_total' => null,
        ]);
});

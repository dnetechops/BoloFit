<?php

use App\Models\Food;
use App\Models\MealEntry;
use App\Models\MealItem;
use App\Models\User;
use Carbon\CarbonImmutable;

beforeEach(function () {
    $this->travelTo(CarbonImmutable::parse('2026-12-15T10:00:00+05:30'));
    $this->user = User::factory()->create(['timezone' => 'Asia/Kolkata']);
    $this->withToken($this->user->createToken('phone')->plainTextToken);
    Food::create(['name' => 'roti', 'aliases' => ['chapati'], 'kcal_per_serving' => 120, 'serving_unit' => 'piece', 'source' => 'manual']);
    Food::create(['name' => 'dal', 'kcal_per_serving' => 180, 'serving_unit' => 'bowl', 'kcal_per_100' => 120, 'source' => 'manual']);
});

function savedMeal(User $u): MealEntry
{
    $m = $u->mealEntries()->create(['meal_slot' => 'lunch', 'logged_at' => '2026-12-15 07:30:00', 'kcal_total' => 240, 'kcal_incomplete' => false]);
    $m->items()->create(['name' => 'roti', 'qty' => 2, 'unit' => 'piece', 'kcal' => 240]);

    return $m;
}

it('edits a meal and recomputes calories server-side', function () {
    $m = savedMeal($this->user);

    $this->patchJson("/api/v1/meals/{$m->id}", [
        'meal_slot' => 'dinner',
        'logged_at' => '2026-12-15T20:15:00',
        'items' => [
            ['name' => ' Chapati ', 'qty' => 3, 'unit' => 'piece', 'kcal' => 1],
            ['name' => 'dal', 'qty' => 1, 'unit' => 'bowl'],
            ['name' => 'mystery pickle'],
        ],
    ])->assertOk()
        ->assertJsonPath('data.meal_slot', 'dinner')
        ->assertJsonPath('data.logged_at', '2026-12-15T20:15:00+05:30')
        ->assertJsonPath('data.kcal_total', 540)
        ->assertJsonPath('data.kcal_incomplete', true)
        ->assertJsonPath('data.items.*.name', ['chapati', 'dal', 'mystery pickle'])
        ->assertJsonPath('data.items.0.kcal', 360)
        ->assertJsonPath('data.items.2.kcal', null);

    expect($m->fresh()->logged_at->toIso8601String())->toBe('2026-12-15T14:45:00+00:00')
        ->and($m->items()->count())->toBe(3);
});

it('keeps the items when only the slot changes', function () {
    $m = savedMeal($this->user);

    $this->patchJson("/api/v1/meals/{$m->id}", ['meal_slot' => 'snack'])->assertOk()
        ->assertJsonPath('data.meal_slot', 'snack')
        ->assertJsonPath('data.kcal_total', 240)
        ->assertJsonPath('data.items.0.name', 'roti');
});

it('accepts a time with an offset', function () {
    $m = savedMeal($this->user);

    $this->patchJson("/api/v1/meals/{$m->id}", ['logged_at' => '2026-12-15T08:00:00Z'])->assertOk()
        ->assertJsonPath('data.logged_at', '2026-12-15T13:30:00+05:30');
});

it('validates meal edits', function (array $body, string $field) {
    $m = savedMeal($this->user);

    $this->patchJson("/api/v1/meals/{$m->id}", $body)->assertUnprocessable()->assertJsonValidationErrors($field);
})->with([
    'unknown slot' => [['meal_slot' => 'brunch'], 'meal_slot'],
    'empty items' => [['items' => []], 'items'],
    'item without a name' => [['items' => [['qty' => 1]]], 'items.0.name'],
    'zero qty' => [['items' => [['name' => 'roti', 'qty' => 0]]], 'items.0.qty'],
    'bad time' => [['logged_at' => 'yesterday-ish'], 'logged_at'],
]);

it('deletes a meal and its items', function () {
    $m = savedMeal($this->user);

    $this->deleteJson("/api/v1/meals/{$m->id}")->assertNoContent();

    expect($this->user->mealEntries()->count())->toBe(0)
        ->and(MealItem::count())->toBe(0);
});

it('edits and deletes an exercise logged in the app', function () {
    $e = $this->user->exerciseEntries()->create(['name' => 'Walk', 'logged_at' => now(), 'duration_min' => 30, 'source' => 'manual']);

    $this->patchJson("/api/v1/exercises/{$e->id}", ['name' => ' Brisk walk ', 'duration_min' => 45, 'distance_km' => null])->assertOk()
        ->assertJsonPath('data.name', 'Brisk walk')
        ->assertJsonPath('data.duration_min', 45)
        ->assertJsonPath('data.source', 'manual');

    $this->deleteJson("/api/v1/exercises/{$e->id}")->assertNoContent();
    expect($this->user->exerciseEntries()->count())->toBe(0);
});

it('refuses to edit or delete a synced workout', function () {
    $e = $this->user->exerciseEntries()->create(['name' => 'Run', 'logged_at' => now(), 'duration_min' => 20, 'source' => 'healthkit', 'external_id' => 'hk-1']);

    $this->patchJson("/api/v1/exercises/{$e->id}", ['duration_min' => 99])->assertStatus(409)
        ->assertJsonPath('code', 'synced_entry_read_only');
    $this->deleteJson("/api/v1/exercises/{$e->id}")->assertStatus(409);

    expect((float) $e->fresh()->duration_min)->toBe(20.0);
});

it('edits and deletes water', function () {
    $w = $this->user->waterEntries()->create(['ml' => 250, 'logged_at' => now()]);

    $this->patchJson("/api/v1/water/{$w->id}", ['ml' => 500])->assertOk()->assertJsonPath('data.ml', 500);
    $this->patchJson("/api/v1/water/{$w->id}", ['ml' => 0])->assertUnprocessable()->assertJsonValidationErrors('ml');

    $this->deleteJson("/api/v1/water/{$w->id}")->assertNoContent();
    expect($this->user->waterEntries()->count())->toBe(0);
});

it('edits manual sleep but not synced sleep', function () {
    $mine = $this->user->sleepEntries()->create(['hours' => 6, 'logged_at' => now(), 'source' => 'manual']);
    $synced = $this->user->sleepEntries()->create(['hours' => 7, 'logged_at' => now(), 'source' => 'health_connect', 'external_id' => 'hc-1']);

    $this->patchJson("/api/v1/sleep/{$mine->id}", ['hours' => 7.5])->assertOk()->assertJsonPath('data.hours', 7.5);
    $this->patchJson("/api/v1/sleep/{$mine->id}", ['hours' => 25])->assertUnprocessable();
    $this->patchJson("/api/v1/sleep/{$synced->id}", ['hours' => 1])->assertStatus(409);
    $this->deleteJson("/api/v1/sleep/{$mine->id}")->assertNoContent();
});

it("never touches someone else's entries", function () {
    $other = User::factory()->create(['timezone' => 'Asia/Kolkata']);
    $m = savedMeal($other);
    $w = $other->waterEntries()->create(['ml' => 250, 'logged_at' => now()]);

    $this->patchJson("/api/v1/meals/{$m->id}", ['meal_slot' => 'snack'])->assertNotFound();
    $this->deleteJson("/api/v1/meals/{$m->id}")->assertNotFound();
    $this->deleteJson("/api/v1/water/{$w->id}")->assertNotFound();

    expect($m->fresh()->meal_slot)->toBe('lunch')->and($w->fresh())->not->toBeNull();
});

it('requires a token', function () {
    $this->app['auth']->forgetGuards();
    $this->withHeaders(['Authorization' => ''])
        ->patchJson('/api/v1/water/1', ['ml' => 300])->assertUnauthorized();
});

it('shows water entries and an editable sleep id on the dashboard', function () {
    $w = $this->user->waterEntries()->create(['ml' => 300, 'logged_at' => now()]);
    $s = $this->user->sleepEntries()->create(['hours' => 6.5, 'logged_at' => now()->subHours(3), 'source' => 'manual']);

    $this->getJson('/api/v1/dashboard/today')->assertOk()
        ->assertJsonPath('data.water.0.id', $w->id)
        ->assertJsonPath('data.water.0.ml', 300)
        ->assertJsonPath('data.sleep.id', $s->id);

    $this->user->sleepEntries()->create(['hours' => 7, 'logged_at' => now()->subHours(2), 'source' => 'healthkit', 'external_id' => 'hk-9']);
    $this->getJson('/api/v1/dashboard/today')->assertOk()
        ->assertJsonPath('data.sleep.source', 'healthkit')
        ->assertJsonPath('data.sleep.id', null);
});

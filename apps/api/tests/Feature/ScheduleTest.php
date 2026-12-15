<?php

use App\Models\Schedule;
use App\Models\User;

beforeEach(function () {
    $this->user = User::factory()->create();
    $this->withToken($this->user->createToken('phone')->plainTextToken);
});

function lunch(array $overrides = []): array
{
    return array_merge(['type' => 'meal', 'label' => 'Lunch', 'time' => '13:00', 'days' => ['mon', 'tue', 'wed', 'thu', 'fri']], $overrides);
}

it('creates a schedule and normalizes time, label and day order', function () {
    $this->postJson('/api/v1/schedules', lunch(['label' => '  Lunch ', 'time' => '7:05', 'days' => ['FRI', 'mon', 'wed']]))
        ->assertCreated()
        ->assertJsonPath('data.label', 'Lunch')
        ->assertJsonPath('data.time', '07:05')
        ->assertJsonPath('data.days', ['mon', 'wed', 'fri'])
        ->assertJsonPath('data.active', true)
        ->assertJsonStructure(['data' => ['id', 'type', 'label', 'time', 'days', 'active', 'updated_at']]);

    expect($this->user->schedules()->sole()->type)->toBe('meal');
});

it('lists only my schedules, active first then by time', function () {
    $other = User::factory()->create();
    $other->schedules()->create(lunch(['label' => 'Not mine', 'active' => true]));
    $this->user->schedules()->create(lunch(['label' => 'Dinner', 'time' => '20:30', 'active' => true]));
    $this->user->schedules()->create(lunch(['label' => 'Old gym', 'type' => 'gym', 'time' => '06:00', 'active' => false]));
    $this->user->schedules()->create(lunch(['label' => 'Breakfast', 'time' => '08:00', 'active' => true]));

    $this->getJson('/api/v1/schedules')->assertOk()
        ->assertJsonCount(3, 'data')
        ->assertJsonPath('data.*.label', ['Breakfast', 'Dinner', 'Old gym'])
        ->assertJsonPath('data.0.time', '08:00');
});

it('shows schedules created by voice that have no time', function () {
    // VoiceLogCommitter can create a schedule without a time ("remind me to drink water").
    $this->user->schedules()->create(['type' => 'water', 'label' => 'Water', 'time' => null, 'days' => [], 'active' => true]);

    $this->getJson('/api/v1/schedules')->assertOk()
        ->assertJsonPath('data.0.time', null)
        ->assertJsonPath('data.0.days', []);
});

it('updates part of a schedule', function () {
    $id = $this->postJson('/api/v1/schedules', lunch())->json('data.id');

    $this->patchJson("/api/v1/schedules/{$id}", ['active' => false])->assertOk()
        ->assertJsonPath('data.active', false)
        ->assertJsonPath('data.time', '13:00');

    $this->patchJson("/api/v1/schedules/{$id}", ['time' => '12:30', 'days' => ['sun', 'sat']])->assertOk()
        ->assertJsonPath('data.time', '12:30')
        ->assertJsonPath('data.days', ['sat', 'sun'])
        ->assertJsonPath('data.active', false);
});

it('deletes a schedule', function () {
    $id = $this->postJson('/api/v1/schedules', lunch())->json('data.id');

    $this->deleteJson("/api/v1/schedules/{$id}")->assertNoContent();

    expect(Schedule::count())->toBe(0);
});

it("can't see, change or delete another user's schedule", function () {
    $theirs = User::factory()->create()->schedules()->create(lunch());

    $this->patchJson("/api/v1/schedules/{$theirs->id}", ['label' => 'Hacked'])->assertNotFound();
    $this->deleteJson("/api/v1/schedules/{$theirs->id}")->assertNotFound();

    expect($theirs->fresh()->label)->toBe('Lunch');
});

it('validates schedules', function (array $payload, string $field) {
    $this->postJson('/api/v1/schedules', $payload)->assertUnprocessable()->assertJsonValidationErrors($field);
})->with([
    'bad type' => [lunch(['type' => 'nap']), 'type'],
    'no label' => [lunch(['label' => ' ']), 'label'],
    'long label' => [lunch(['label' => str_repeat('x', 51)]), 'label'],
    'no time' => [lunch(['time' => null]), 'time'],
    'bad time' => [lunch(['time' => '25:00']), 'time'],
    'no days' => [lunch(['days' => []]), 'days'],
    'bad day' => [lunch(['days' => ['mon', 'funday']]), 'days.1'],
    'repeated day' => [lunch(['days' => ['mon', 'mon']]), 'days.0'],
]);

it('caps the number of reminders per user', function () {
    foreach (range(1, 30) as $i) {
        $this->user->schedules()->create(lunch(['label' => "R{$i}"]));
    }

    $this->postJson('/api/v1/schedules', lunch())->assertUnprocessable()->assertJsonValidationErrors('type');
});

it('requires a token', function () {
    $this->withoutToken()->getJson('/api/v1/schedules')->assertUnauthorized();
});

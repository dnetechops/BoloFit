<?php

use App\Models\User;
use App\Models\VoiceLog;

it('updates the profile fields', function () {
    $user = User::factory()->create();
    $token = $user->createToken('t')->plainTextToken;

    $this->withToken($token)->patchJson('/api/v1/me', [
        'name' => 'Asha K',
        'timezone' => 'America/Toronto',
        'height_cm' => 165.5,
        'weight_kg' => 61.2,
        'date_of_birth' => '1992-04-10',
        'sex' => 'female',
        'daily_water_goal_ml' => 3000,
        'daily_step_goal' => 10000,
    ])->assertOk()
        ->assertJsonPath('data.name', 'Asha K')
        ->assertJsonPath('data.timezone', 'America/Toronto')
        ->assertJsonPath('data.height_cm', 165.5)
        ->assertJsonPath('data.weight_kg', 61.2)
        ->assertJsonPath('data.date_of_birth', '1992-04-10')
        ->assertJsonPath('data.sex', 'female')
        ->assertJsonPath('data.daily_water_goal_ml', 3000)
        ->assertJsonPath('data.daily_step_goal', 10000);

    expect($user->fresh()->timezone)->toBe('America/Toronto');
});

it('applies partial updates and can clear nullable fields', function () {
    $user = User::factory()->create(['height_cm' => 170, 'daily_step_goal' => 9000]);

    $this->withToken($user->createToken('t')->plainTextToken)
        ->patchJson('/api/v1/me', ['height_cm' => null])
        ->assertOk()
        ->assertJsonPath('data.height_cm', null)
        ->assertJsonPath('data.daily_step_goal', 9000);
});

it('ignores fields that are not editable', function () {
    $user = User::factory()->create(['email' => 'asha@example.com']);

    $this->withToken($user->createToken('t')->plainTextToken)
        ->patchJson('/api/v1/me', ['email' => 'evil@example.com', 'id' => 999])
        ->assertOk();

    expect($user->fresh()->email)->toBe('asha@example.com')->and($user->fresh()->id)->not->toBe(999);
});

it('rejects invalid profile values', function (array $payload, string $field) {
    $user = User::factory()->create();

    $this->withToken($user->createToken('t')->plainTextToken)
        ->patchJson('/api/v1/me', $payload)
        ->assertUnprocessable()
        ->assertJsonValidationErrors($field);
})->with([
    'empty name' => [['name' => ''], 'name'],
    'bad timezone' => [['timezone' => 'Nowhere/Land'], 'timezone'],
    'height too small' => [['height_cm' => 10], 'height_cm'],
    'weight too big' => [['weight_kg' => 1000], 'weight_kg'],
    'dob in future' => [['date_of_birth' => now()->addDay()->format('Y-m-d')], 'date_of_birth'],
    'dob wrong format' => [['date_of_birth' => '10/04/1992'], 'date_of_birth'],
    'unknown sex' => [['sex' => 'robot'], 'sex'],
    'water goal null' => [['daily_water_goal_ml' => null], 'daily_water_goal_ml'],
    'step goal not int' => [['daily_step_goal' => 'lots'], 'daily_step_goal'],
]);

it('only ever returns and edits the token owner', function () {
    $asha = User::factory()->create(['name' => 'Asha']);
    $ravi = User::factory()->create(['name' => 'Ravi']);

    $this->withToken($asha->createToken('t')->plainTextToken)
        ->getJson('/api/v1/me')
        ->assertOk()
        ->assertJsonPath('data.id', $asha->id)
        ->assertJsonMissing(['name' => 'Ravi']);

    $this->withToken($asha->createToken('t2')->plainTextToken)
        ->patchJson('/api/v1/me', ['name' => 'Hacked', 'id' => $ravi->id])
        ->assertOk();

    expect($ravi->fresh()->name)->toBe('Ravi')->and($asha->fresh()->name)->toBe('Hacked');
});

it("can't confirm another user's voice log", function () {
    $asha = User::factory()->create();
    $ravi = User::factory()->create();
    $ravisLog = VoiceLog::create([
        'user_id' => $ravi->id, 'source' => 'text', 'transcript' => 'chai', 'status' => 'draft',
        'parsed' => ['entries' => [], 'schedule_changes' => [], 'unclear' => []],
    ]);

    $this->withToken($asha->createToken('t')->plainTextToken)
        ->postJson("/api/v1/voice-logs/{$ravisLog->id}/confirm", [
            'draft' => ['entries' => [], 'schedule_changes' => []],
        ])
        ->assertNotFound();

    expect($ravisLog->fresh()->status)->toBe('draft');
});

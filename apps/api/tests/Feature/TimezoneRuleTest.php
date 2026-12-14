<?php

use App\Models\User;
use App\Services\Timezone\TimezoneNormalizer;

it('accepts canonical zones and stores legacy aliases as canonical', function (string $sent, string $stored) {
    $this->postJson('/api/v1/auth/register', [
        'name' => 'Asha', 'email' => 'asha@example.com', 'password' => 'secret-pass-1', 'timezone' => $sent,
    ])->assertCreated()->assertJsonPath('data.user.timezone', $stored);
})->with([
    ['Asia/Kolkata', 'Asia/Kolkata'],
    ['Asia/Calcutta', 'Asia/Kolkata'],
    ['America/Argentina/Buenos_Aires', 'America/Argentina/Buenos_Aires'],
    ['US/Eastern', 'America/New_York'],
    ['UTC', 'UTC'],
    ['GMT', 'UTC'],
    ['Etc/UTC', 'UTC'],
]);

it('normalizes on profile update too', function () {
    $user = User::factory()->create();

    $this->withToken($user->createToken('t')->plainTextToken)
        ->patchJson('/api/v1/me', ['timezone' => 'Asia/Katmandu'])
        ->assertOk()
        ->assertJsonPath('data.timezone', 'Asia/Kathmandu');
});

it('rejects abbreviations, offsets and made-up zones', function (string $zone) {
    $user = User::factory()->create();

    $this->withToken($user->createToken('t')->plainTextToken)
        ->patchJson('/api/v1/me', ['timezone' => $zone])
        ->assertUnprocessable()
        ->assertJsonValidationErrors('timezone');
})->with(['EST', 'IST', '+05:30', 'Mars/Olympus', 'asia kolkata', '']);

it('maps every alias to a zone this server knows', function () {
    $known = DateTimeZone::listIdentifiers();
    foreach (TimezoneNormalizer::ALIASES as $alias => $canonical) {
        expect(in_array($canonical, $known, true))->toBeTrue("{$alias} -> {$canonical} unknown");
    }
});

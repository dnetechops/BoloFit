<?php

use App\Models\User;
use Carbon\CarbonImmutable;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\Http;

/*
 * M29 offline logging: the phone queues a log and sends it later with said_at,
 * so relative times resolve against when the user spoke, not when it reached us.
 */

beforeEach(function () {
    config(['groq.api_key' => 'test-key']);
    $this->user = User::factory()->create(['timezone' => 'Asia/Kolkata']);
    $this->withToken($this->user->createToken('phone')->plainTextToken);
    Http::fake(['api.groq.com/*' => Http::response(['choices' => [['message' => ['content' => json_encode(
        ['entries' => [], 'schedule_changes' => [], 'unclear' => []],
    )]]]])]);
    CarbonImmutable::setTestNow('2026-12-17T10:00:00Z');
});

afterEach(fn () => CarbonImmutable::setTestNow());

function sentNow(): array
{
    $now = null;
    Http::assertSent(function (Request $req) use (&$now) {
        $user = json_decode($req['messages'][1]['content'], true);
        $now = [$user['now'], $user['weekday']];

        return true;
    });

    return $now;
}

it('resolves "now" against said_at in the device timezone', function () {
    $this->postJson('/api/v1/voice-logs', [
        'text' => 'had poha this morning', 'timezone' => 'Asia/Kolkata', 'said_at' => '2026-12-15T02:30:00Z',
    ])->assertOk();

    expect(sentNow())->toBe(['2026-12-15T08:00', 'tue']);
});

it('uses the server clock when said_at is absent', function () {
    $this->postJson('/api/v1/voice-logs', ['text' => 'had poha', 'timezone' => 'Asia/Kolkata'])->assertOk();

    expect(sentNow())->toBe(['2026-12-17T15:30', 'thu']);
});

it('rejects a said_at too old, in the future or not a date', function (string $saidAt) {
    $this->postJson('/api/v1/voice-logs', ['text' => 'had poha', 'timezone' => 'Asia/Kolkata', 'said_at' => $saidAt])
        ->assertUnprocessable()->assertJsonValidationErrors('said_at');
    Http::assertNothingSent();
})->with([
    'eight days old' => '2026-12-09T09:00:00Z',
    'an hour ahead' => '2026-12-17T11:00:00Z',
    'garbage' => 'yesterday-ish',
]);

it('accepts a small clock skew ahead', function () {
    $this->postJson('/api/v1/voice-logs', [
        'text' => 'had poha', 'timezone' => 'Asia/Kolkata', 'said_at' => '2026-12-17T10:03:00+00:00',
    ])->assertOk();
});

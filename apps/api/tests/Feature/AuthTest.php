<?php

use App\Models\User;
use Illuminate\Support\Facades\RateLimiter;

beforeEach(fn () => RateLimiter::clear('login'));

function registerPayload(array $overrides = []): array
{
    return array_merge([
        'name' => 'Asha',
        'email' => 'Asha@Example.com',
        'password' => 'secret-pass-1',
        'timezone' => 'Asia/Kolkata',
        'device_name' => 'pixel-8',
    ], $overrides);
}

it('registers a user and returns a working token', function () {
    $res = $this->postJson('/api/v1/auth/register', registerPayload())
        ->assertCreated()
        ->assertJsonPath('data.token_type', 'Bearer')
        ->assertJsonPath('data.user.email', 'asha@example.com')
        ->assertJsonPath('data.user.timezone', 'Asia/Kolkata')
        ->assertJsonPath('data.user.daily_water_goal_ml', 2500)
        ->assertJsonMissingPath('data.user.password');

    $this->withToken($res->json('data.token'))
        ->getJson('/api/v1/me')
        ->assertOk()
        ->assertJsonPath('data.name', 'Asha');

    expect(User::first()->tokens()->first()->name)->toBe('pixel-8');
});

it('rejects invalid registration', function (array $override, string $field) {
    User::factory()->create(['email' => 'taken@example.com']);

    $this->postJson('/api/v1/auth/register', registerPayload($override))
        ->assertUnprocessable()
        ->assertJsonValidationErrors($field);
})->with([
    'missing name' => [['name' => ''], 'name'],
    'bad email' => [['email' => 'not-an-email'], 'email'],
    'duplicate email (case-insensitive)' => [['email' => 'TAKEN@example.com'], 'email'],
    'short password' => [['password' => 'short'], 'password'],
    'bad timezone' => [['timezone' => 'Mars/Olympus'], 'timezone'],
    'missing timezone' => [['timezone' => null], 'timezone'],
]);

it('logs in with any email casing and returns a token', function () {
    User::factory()->create(['email' => 'asha@example.com', 'password' => 'secret-pass-1']);

    $this->postJson('/api/v1/auth/login', ['email' => 'ASHA@example.com', 'password' => 'secret-pass-1'])
        ->assertOk()
        ->assertJsonStructure(['data' => ['token', 'token_type', 'user' => ['id', 'email']]]);
});

it('gives the same error for a wrong password and an unknown email', function () {
    User::factory()->create(['email' => 'asha@example.com', 'password' => 'secret-pass-1']);

    $wrong = $this->postJson('/api/v1/auth/login', ['email' => 'asha@example.com', 'password' => 'nope'])
        ->assertUnprocessable()->json('errors.email');
    $unknown = $this->postJson('/api/v1/auth/login', ['email' => 'ghost@example.com', 'password' => 'nope'])
        ->assertUnprocessable()->json('errors.email');

    expect($wrong)->toBe($unknown);
});

it('validates login input', function () {
    $this->postJson('/api/v1/auth/login', [])
        ->assertUnprocessable()
        ->assertJsonValidationErrors(['email', 'password']);
});

it('throttles login after 5 attempts per email per minute', function () {
    User::factory()->create(['email' => 'asha@example.com', 'password' => 'secret-pass-1']);

    foreach (range(1, 5) as $_) {
        $this->postJson('/api/v1/auth/login', ['email' => 'asha@example.com', 'password' => 'nope'])->assertUnprocessable();
    }

    $this->postJson('/api/v1/auth/login', ['email' => 'asha@example.com', 'password' => 'secret-pass-1'])
        ->assertTooManyRequests();
});

it('logs out by revoking only the current token', function () {
    $user = User::factory()->create();
    $phone = $user->createToken('phone')->plainTextToken;
    $tablet = $user->createToken('tablet')->plainTextToken;

    $this->withToken($phone)->postJson('/api/v1/auth/logout')->assertNoContent();
    $this->app['auth']->forgetGuards();

    $this->withToken($phone)->getJson('/api/v1/me')->assertUnauthorized();
    $this->app['auth']->forgetGuards();
    $this->withToken($tablet)->getJson('/api/v1/me')->assertOk();
    expect($user->tokens()->count())->toBe(1);
});

it('requires a token for protected endpoints', function (string $method, string $uri) {
    $this->json($method, $uri)->assertUnauthorized();
    $this->withToken('1|not-a-real-token')->json($method, $uri)->assertUnauthorized();
})->with([
    ['GET', '/api/v1/me'],
    ['PATCH', '/api/v1/me'],
    ['POST', '/api/v1/auth/logout'],
]);

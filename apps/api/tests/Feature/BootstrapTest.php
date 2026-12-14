<?php

use App\Models\Food;
use App\Models\User;
use App\Services\VoiceLog\FoodMatcher;
use App\Services\VoiceLog\VoiceLogParser;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\Facades\Schema;

it('loads the voice-log contract from packages/contracts', function () {
    expect(config('groq.schema_path'))->toBeFile();

    $schema = VoiceLogParser::schema();

    expect($schema)->not->toHaveKey('$comment')
        ->and($schema['required'])->toBe(['entries', 'schedule_changes', 'unclear']);
});

it('registers the voice-log limiter at 10/min and 150/day per user', function () {
    $user = User::factory()->make(['id' => 42]);
    $request = Request::create('/api/v1/voice-logs', 'POST');
    $request->setUserResolver(fn () => $user);

    $limits = RateLimiter::limiter('voice-log')($request);

    expect($limits)->toHaveCount(2)
        ->and($limits[0]->maxAttempts)->toBe(10)
        ->and($limits[0]->decaySeconds)->toBe(60)
        ->and($limits[0]->key)->toContain('42')
        ->and($limits[1]->maxAttempts)->toBe(150)
        ->and($limits[1]->decaySeconds)->toBe(86400)
        ->and($limits[0]->key)->not->toBe($limits[1]->key);
});

it('runs every migration, including the health core tables', function () {
    foreach (['users', 'personal_access_tokens', 'voice_logs', 'foods', 'meal_entries', 'meal_items',
        'exercises', 'exercise_entries', 'water_entries', 'sleep_entries', 'schedules', 'daily_metrics'] as $table) {
        expect(Schema::hasTable($table))->toBeTrue("missing table {$table}");
    }
});

it('gives users api tokens and the health relations', function () {
    $user = User::factory()->create();

    expect($user->createToken('test')->plainTextToken)->toBeString();

    foreach (['voiceLogs', 'mealEntries', 'exerciseEntries', 'waterEntries', 'sleepEntries', 'schedules', 'dailyMetrics'] as $relation) {
        expect($user->{$relation}()->count())->toBe(0);
    }
});

it('maps the Food model to the foods table so FoodMatcher can find foods by name or alias', function () {
    Food::create(['name' => 'roti', 'aliases' => ['chapati', 'phulka'], 'kcal_per_serving' => 120, 'serving_unit' => 'piece', 'source' => 'manual']);

    $matcher = app(FoodMatcher::class);

    expect($matcher->match('Roti', 2, 'piece'))->toMatchArray(['kcal' => 240.0, 'source' => 'db'])
        ->and($matcher->match('chapati', 1, null))->toMatchArray(['kcal' => 120.0, 'source' => 'db'])
        ->and($matcher->match('unicorn steak', 1, null))->toMatchArray(['food_id' => null, 'source' => 'unmatched']);
});

<?php

use App\Models\GroqCall;
use App\Models\User;
use App\Models\VoiceLog;
use App\Services\Costs\GroqCostReport;
use Database\Seeders\FoodSeeder;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Http;

/* M33: Groq usage is recorded from real calls (counts only) and turned into a cost per log. */

function costDraft(): array
{
    return [
        'choices' => [['index' => 0, 'finish_reason' => 'stop', 'message' => ['role' => 'assistant', 'content' => json_encode([
            'entries' => [[
                'type' => 'meal', 'logged_at' => null, 'meal_slot' => 'snack',
                'food_items' => [['name' => 'chai', 'qty' => 1, 'unit' => 'cup']],
                'exercise_name' => null, 'duration_min' => null, 'distance_km' => null, 'sets' => null,
                'reps' => null, 'weight_kg' => null, 'water_ml' => null, 'sleep_hours' => null, 'note' => null,
            ]],
            'schedule_changes' => [],
            'unclear' => [],
        ])]]],
        'usage' => ['prompt_tokens' => 2000, 'completion_tokens' => 400, 'total_tokens' => 2400],
    ];
}

beforeEach(function () {
    config([
        'groq.api_key' => 'test-key',
        'costs.groq' => ['stt_per_hour' => 0.04, 'stt_min_seconds' => 10, 'parse_input_per_m' => 0.15,
            'parse_output_per_m' => 0.75, 'prices_as_of' => 'test'],
    ]);
    $this->seed(FoodSeeder::class);
    $this->user = User::factory()->create(['timezone' => 'Asia/Kolkata']);
    $this->withToken($this->user->createToken('phone')->plainTextToken);
});

it('records a typed log\'s parse call: tokens and model, nothing said', function () {
    Http::fake(['api.groq.com/openai/v1/chat/completions' => Http::response(costDraft())]);

    $this->postJson('/api/v1/voice-logs', ['text' => 'ek cup chai', 'timezone' => 'Asia/Kolkata'])->assertOk();

    $call = GroqCall::sole();
    expect($call->only(['kind', 'source', 'model', 'status', 'prompt_tokens', 'completion_tokens', 'audio_seconds']))->toBe([
        'kind' => 'parse', 'source' => 'app', 'model' => config('groq.parse_model'), 'status' => 200,
        'prompt_tokens' => 2000, 'completion_tokens' => 400, 'audio_seconds' => null,
    ]);
    // No column can hold who or what: the table has no user, transcript or content field.
    expect(array_keys($call->getAttributes()))->not->toContain('user_id', 'transcript', 'content');
});

it('records a spoken log\'s speech call with audio seconds from the file size', function () {
    Http::fake([
        'api.groq.com/openai/v1/audio/transcriptions' => Http::response(['text' => 'Ek cup chai pi.']),
        'api.groq.com/openai/v1/chat/completions' => Http::response(costDraft()),
    ]);
    $file = new UploadedFile(base_path('tests/fixtures/audio/ios-m4a-brand.m4a'), 'voice.m4a', 'audio/mp4', null, true);

    $this->post('/api/v1/voice-logs', ['audio' => $file, 'timezone' => 'Asia/Kolkata'], ['Accept' => 'application/json'])->assertOk();

    $stt = GroqCall::where('kind', 'stt')->sole();
    // 14,421 bytes at 64 kbps is about 1.8 s.
    expect($stt->model)->toBe(config('groq.stt_model'))
        ->and($stt->audio_seconds)->toEqualWithDelta(1.8, 0.1)
        ->and(GroqCall::where('kind', 'parse')->count())->toBe(1);
});

it('ignores calls to other hosts and records failed Groq calls as failed', function () {
    Http::fake([
        'example.com/*' => Http::response(['usage' => ['prompt_tokens' => 1]]),
        'api.groq.com/openai/v1/chat/completions' => Http::response(['error' => 'busy'], 503),
    ]);
    Http::get('https://example.com/chat/completions');
    $this->postJson('/api/v1/voice-logs', ['text' => 'ek cup chai', 'timezone' => 'Asia/Kolkata']);

    expect(GroqCall::count())->toBeGreaterThan(0)
        ->and(GroqCall::where('status', 503)->count())->toBe(GroqCall::count()); // retries included
});

it('works out cost per log and per person per month from recorded usage', function () {
    $other = User::factory()->create();
    foreach ([$this->user, $this->user, $other, $other] as $i => $u) {
        VoiceLog::create(['user_id' => $u->id, 'source' => $i === 0 ? 'voice' : 'text', 'status' => 'confirmed', 'transcript' => 'x', 'timezone' => 'UTC']);
        GroqCall::create(['kind' => 'parse', 'source' => 'app', 'model' => 'm', 'status' => 200, 'prompt_tokens' => 2000, 'completion_tokens' => 400]);
    }
    GroqCall::create(['kind' => 'stt', 'source' => 'app', 'model' => 'w', 'status' => 200, 'audio_seconds' => 4]); // billed as 10 s
    GroqCall::create(['kind' => 'parse', 'source' => 'app', 'model' => 'm', 'status' => 500, 'prompt_tokens' => 9_999_999]); // not billed
    GroqCall::create(['kind' => 'parse', 'source' => 'console', 'model' => 'm', 'status' => 200, 'prompt_tokens' => 1_000_000]); // eval
    // A usual-meal repeat never calls Groq, so it isn't a log here.
    VoiceLog::create(['user_id' => $other->id, 'source' => 'text', 'origin' => 'repeat', 'status' => 'confirmed', 'transcript' => 'x', 'timezone' => 'UTC']);

    $r = app(GroqCostReport::class)->forDays(30);

    // Parse: 8,000 in x $0.15/M + 1,600 out x $0.75/M = $0.0024. Speech: 10 s x $0.04/h = $0.000111.
    expect($r['logs'])->toBe(4)->and($r['voice_logs'])->toBe(1)->and($r['users'])->toBe(2)
        ->and($r['calls'])->toBe(['stt' => 1, 'parse' => 4, 'failed' => 1])
        ->and($r['tokens']['prompt_per_parse'])->toBe(2000)
        ->and($r['cost']['parse'])->toBe(0.0024)
        ->and($r['cost']['stt'])->toBe(0.0001)
        ->and($r['per_log'])->toEqualWithDelta(0.000628, 0.000001)
        ->and($r['logs_per_user_day'])->toBe(0.07)
        ->and($r['per_user_month'])->toEqualWithDelta(0.000628 * (4 / 2 / 30) * 30, 0.0001)
        ->and($r['console_cost'])->toBe(0.15);

    $this->artisan('costs:report')->expectsOutputToContain('Cost per log')->assertSuccessful();
});

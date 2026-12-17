<?php

use App\Models\GroqCall;
use App\Models\User;
use App\Services\Costs\GroqCostReport;
use App\Services\Groq\GroqClient;
use App\Services\Llm\LlmGateway;
use Illuminate\Http\Client\Request;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Laravel\Sanctum\Sanctum;

/** M34: Groq key pool, OpenAI backup, monthly Groq token budget. */
const DRAFT = ['entries' => [], 'schedule_changes' => [], 'unclear' => []];

function chatOk(int $in = 1000, int $out = 100): array
{
    return ['choices' => [['index' => 0, 'message' => ['role' => 'assistant', 'content' => json_encode(DRAFT)]]],
        'usage' => ['prompt_tokens' => $in, 'completion_tokens' => $out]];
}

/** Fake answering by which key or host was used. $answers: label => [status, body]. Records who was asked. */
function fakeProviders(array $answers, array &$asked): void
{
    Http::fake(function (Request $r) use ($answers, &$asked) {
        $who = str_contains($r->url(), 'api.openai.com') ? 'openai' : substr($r->header('Authorization')[0] ?? '', 7);
        $asked[] = $who;
        [$status, $body, $headers] = $answers[$who] + [2 => []];

        return Http::response($body, $status, $headers);
    });
}

function parse(): array
{
    return app(GroqClient::class)->structured([['role' => 'user', 'content' => 'x']], 'voice_log', ['type' => 'object']);
}

beforeEach(function () {
    config(['groq.api_key' => 'k1', 'llm.groq_extra_keys' => ['k2'], 'llm.openai.api_key' => null]);
    Cache::flush();
});

it('is what the app gets in place of GroqClient', function () {
    expect(app(GroqClient::class))->toBeInstanceOf(LlmGateway::class);
});

it('moves to the next Groq key when one is rate limited, and rests the limited one', function () {
    $asked = [];
    fakeProviders(['k1' => [429, ['error' => 'limit'], ['Retry-After' => '30']], 'k2' => [200, chatOk()]], $asked);

    expect(parse())->toBe(DRAFT)->and($asked)->toBe(['k1', 'k2']); // no retries on a 429 when a backup exists

    $asked = [];
    parse();
    expect($asked)->toBe(['k2']); // k1 still resting
});

it('falls back to OpenAI with its own model when every Groq key fails', function () {
    config(['llm.openai.api_key' => 'sk-test']);
    $asked = [];
    fakeProviders(['k1' => [429, []], 'k2' => [401, []], 'openai' => [200, chatOk(900, 80)]], $asked);

    expect(parse())->toBe(DRAFT)->and($asked)->toBe(['k1', 'k2', 'openai']);
    Http::assertSent(fn (Request $r) => str_contains($r->url(), 'api.openai.com/v1/chat/completions')
        && $r['model'] === 'gpt-4o-mini' && $r['response_format']['json_schema']['strict'] === true);

    $openai = GroqCall::where('provider', 'openai')->sole();
    expect($openai->prompt_tokens)->toBe(900)->and(GroqCall::where('provider', 'groq')->count())->toBe(2);
});

it('sends speech to the backup too', function () {
    config(['groq.api_key' => 'k1', 'llm.groq_extra_keys' => [], 'llm.openai.api_key' => 'sk-test']);
    $asked = [];
    fakeProviders(['k1' => [503, []], 'openai' => [200, ['text' => ' two roti ']]], $asked);

    $text = app(GroqClient::class)->transcribe(UploadedFile::fake()->createWithContent('a.m4a', str_repeat('x', 8000)));

    expect($text)->toBe('two roti')->and(array_values(array_unique($asked)))->toBe(['k1', 'openai']);
    Http::assertSent(fn (Request $r) => str_contains($r->url(), 'openai.com/v1/audio/transcriptions'));
    expect(GroqCall::where('provider', 'openai')->where('kind', 'stt')->count())->toBe(1);
});

it('does not fail over on a bad request: it would fail everywhere', function () {
    $asked = [];
    fakeProviders(['k1' => [400, ['error' => 'schema']], 'k2' => [200, chatOk()]], $asked);

    expect(fn () => parse())->toThrow(RuntimeException::class, 'Groq parse failed: 400');
    expect(array_unique($asked))->toBe(['k1']);
});

it('still tries resting providers when nothing else is left', function () {
    config(['llm.groq_extra_keys' => []]);
    Http::fake(['api.groq.com/*' => Http::sequence()->push([], 429)->push([], 429)->push([], 429)->push(chatOk())]);
    expect(fn () => parse())->toThrow(RuntimeException::class, 'Groq parse failed: 429');

    expect(parse())->toBe(DRAFT); // k1 is resting but is all there is, so it is asked again
});

it('needs at least one key', function () {
    config(['groq.api_key' => null, 'llm.groq_extra_keys' => []]);
    expect(fn () => parse())->toThrow(RuntimeException::class, 'GROQ_API_KEY is not set.');
});

it('logs through the API on the backup when Groq is down', function () {
    config(['groq.api_key' => 'k1', 'llm.groq_extra_keys' => [], 'llm.openai.api_key' => 'sk-test']);
    Sanctum::actingAs(User::factory()->create());
    $asked = [];
    fakeProviders(['k1' => [500, []], 'openai' => [200, chatOk()]], $asked);

    $this->postJson('/api/v1/voice-logs', ['text' => 'two roti', 'timezone' => 'Asia/Kolkata'])->assertOk();
    expect(end($asked))->toBe('openai');
});

it('counts Groq tokens this month against the budget and warns at 80 %', function () {
    $this->travelTo(now()->parse('2026-12-20 10:00:00', 'UTC'));
    config(['llm.groq_monthly_tokens' => 10000]);
    $row = ['kind' => 'parse', 'source' => 'app', 'status' => 200, 'completion_tokens' => 0];
    GroqCall::create($row + ['provider' => 'groq', 'prompt_tokens' => 8500]);
    GroqCall::create(['status' => 429, 'provider' => 'groq', 'prompt_tokens' => 9999] + $row); // failed: not billed
    GroqCall::create($row + ['provider' => 'openai', 'prompt_tokens' => 9999]);
    $this->travelTo(now()->parse('2026-11-30 23:00:00', 'UTC'));
    GroqCall::create($row + ['provider' => 'groq', 'prompt_tokens' => 9999]); // last month
    $this->travelTo(now()->parse('2026-12-20 10:00:00', 'UTC'));

    $b = app(GroqCostReport::class)->forDays(30)['budget'];
    expect($b)->toMatchArray(['used' => 8500, 'limit' => 10000, 'share' => 0.85, 'alert' => true, 'month' => '2026-12']);

    $this->artisan('costs:report')->expectsOutputToContain('Groq token budget nearly used up')->assertSuccessful();
});

it('prices backup calls at OpenAI prices', function () {
    config(['costs.openai.parse_input_per_m' => 1.0, 'costs.openai.parse_output_per_m' => 0, 'costs.groq.parse_input_per_m' => 0.1, 'costs.groq.parse_output_per_m' => 0]);
    $row = ['kind' => 'parse', 'source' => 'app', 'status' => 200, 'prompt_tokens' => 1_000_000, 'completion_tokens' => 0];
    GroqCall::create($row + ['provider' => 'groq']);
    GroqCall::create($row + ['provider' => 'openai']);

    $r = app(GroqCostReport::class)->forDays(30);
    expect($r['cost']['parse'])->toBe(1.1)->and($r['by_provider'])->toBe(['groq' => 1, 'openai' => 1]);
});

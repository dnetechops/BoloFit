<?php

use App\Models\GroqCall;
use App\Services\Costs\GroqCostReport;
use App\Services\VoiceLog\VoiceLogParser;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\Http;

/** M35: a leaner parse request (fewer Groq tokens per log), same contract. */
function sendParse(): Request
{
    Http::fake(['api.groq.com/*' => Http::response(['choices' => [['message' => ['content' => json_encode(['entries' => [], 'schedule_changes' => [], 'unclear' => []])]]]])]);
    app(VoiceLogParser::class)->parse('two roti', 'Asia/Kolkata', [
        ['type' => 'gym', 'label' => 'Gym', 'time' => '07:00', 'days' => ['mon', 'tue', 'wed', 'thu', 'fri']],
    ]);
    $sent = null;
    Http::assertSent(function (Request $r) use (&$sent) {
        $sent = $r;

        return true;
    });

    return $sent;
}

beforeEach(fn () => config(['groq.api_key' => 'k', 'llm.groq_extra_keys' => [], 'llm.openai.api_key' => null]));

it('sends the contract schema without its descriptions, same shape', function () {
    $contract = VoiceLogParser::schema();
    $sent = VoiceLogParser::modelSchema();

    expect(json_encode($sent))->not->toContain('"description"')
        ->and($sent['required'])->toBe($contract['required'])
        ->and(array_keys($sent['properties']['entries']['items']['properties']))
        ->toBe(array_keys($contract['properties']['entries']['items']['properties']))
        ->and(json_encode($contract))->toContain('"description"'); // the contract file itself is untouched
});

it('keeps the guidance the descriptions carried in the prompt', function () {
    $system = sendParse()['messages'][0]['content'];
    foreach (['YYYY-MM-DDTHH:MM', 'tbsp', 'bench press', '24h HH:MM', 'never guess', 'food_items [] unless meal'] as $rule) {
        expect(str_contains(strtolower($system), strtolower($rule)))->toBeTrue("missing: {$rule}");
    }
});

it('stays lean: system prompt + schema under 3,600 characters (was 4,460)', function () {
    $r = sendParse();
    expect(strlen($r['messages'][0]['content']) + strlen(json_encode($r['response_format'])))->toBeLessThan(3600);
});

it('sends reminder days compactly', function () {
    expect(VoiceLogParser::compactSchedule([
        ['label' => 'a', 'days' => ['sun', 'mon', 'tue', 'wed', 'thu', 'fri', 'sat']],
        ['label' => 'b', 'days' => ['mon', 'tue', 'wed', 'thu', 'fri']],
        ['label' => 'c', 'days' => ['sat', 'sun']],
        ['label' => 'd', 'days' => ['wed', 'mon']],
    ]))->sequence(
        fn ($s) => $s->days->toBe('daily'),
        fn ($s) => $s->days->toBe('weekdays'),
        fn ($s) => $s->days->toBe('weekends'),
        fn ($s) => $s->days->toBe('mon,wed'),
    );
    expect(json_decode(sendParse()['messages'][1]['content'], true)['user_schedule'][0]['days'])->toBe('weekdays');
});

it('sends reasoning effort to gpt-oss on Groq only when set', function () {
    expect(sendParse()->data())->not->toHaveKey('reasoning_effort');

    config(['llm.groq_reasoning_effort' => 'low']);
    expect(sendParse()['reasoning_effort'])->toBe('low');

    config(['groq.parse_model' => 'llama-3.3-70b-versatile']);
    expect(sendParse()->data())->not->toHaveKey('reasoning_effort');
});

it('reports tokens per parse of eval runs apart from app use', function () {
    GroqCall::create(['provider' => 'groq', 'kind' => 'parse', 'source' => 'console', 'status' => 200, 'prompt_tokens' => 1000, 'completion_tokens' => 300]);
    GroqCall::create(['provider' => 'groq', 'kind' => 'parse', 'source' => 'console', 'status' => 200, 'prompt_tokens' => 800, 'completion_tokens' => 100]);

    expect(app(GroqCostReport::class)->forDays(1)['console_tokens_per_parse'])->toBe(['in' => 900, 'out' => 200, 'calls' => 2]);
    $this->artisan('costs:report')->expectsOutputToContain('900 / 200 (2 calls)')->assertSuccessful();
});

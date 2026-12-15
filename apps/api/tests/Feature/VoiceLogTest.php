<?php

use App\Models\User;
use App\Models\VoiceLog;
use Carbon\CarbonImmutable;
use Database\Seeders\FoodSeeder;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\Http;

/*
 * Text logging end to end: POST /voice-logs -> draft, POST /voice-logs/{id}/confirm -> rows.
 * Groq is always faked (Http::preventStrayRequests() is on for every Feature test).
 */

const GROQ_CHAT = 'api.groq.com/openai/v1/chat/completions';

/** A Groq chat-completions body whose content is the given voice-log JSON (strict-mode shape). */
function groqReply(array $parsed): array
{
    return [
        'id' => 'chatcmpl-test',
        'object' => 'chat.completion',
        'model' => 'openai/gpt-oss-120b',
        'choices' => [[
            'index' => 0,
            'finish_reason' => 'stop',
            'message' => ['role' => 'assistant', 'content' => json_encode($parsed)],
        ]],
        'usage' => ['prompt_tokens' => 900, 'completion_tokens' => 180, 'total_tokens' => 1080],
    ];
}

/** One strict-mode entry: every key present, unused ones null. */
function entry(array $fields): array
{
    return array_merge([
        'type' => 'meal', 'logged_at' => null, 'meal_slot' => null, 'food_items' => [],
        'exercise_name' => null, 'duration_min' => null, 'distance_km' => null, 'sets' => null,
        'reps' => null, 'weight_kg' => null, 'water_ml' => null, 'sleep_hours' => null, 'note' => null,
    ], $fields);
}

/** What Groq returns for "2 roti, dal and curd for lunch, then walked 30 minutes". */
function lunchAndWalk(): array
{
    return [
        'entries' => [
            entry(['type' => 'meal', 'logged_at' => '2026-12-14T13:00', 'meal_slot' => 'lunch', 'food_items' => [
                ['name' => 'roti', 'qty' => 2, 'unit' => 'piece'],
                ['name' => 'dal', 'qty' => null, 'unit' => null],
                ['name' => 'curd', 'qty' => null, 'unit' => null],
            ]]),
            entry(['type' => 'exercise', 'logged_at' => '2026-12-14T13:45', 'exercise_name' => 'walking', 'duration_min' => 30]),
        ],
        'schedule_changes' => [],
        'unclear' => [],
    ];
}

beforeEach(function () {
    config(['groq.api_key' => 'test-key']);
    $this->seed(FoodSeeder::class);
    $this->user = User::factory()->create(['timezone' => 'Asia/Kolkata']);
    $this->withToken($this->user->createToken('phone')->plainTextToken);
});

function logText(string $text, string $tz = 'Asia/Kolkata')
{
    return test()->postJson('/api/v1/voice-logs', ['text' => $text, 'timezone' => $tz]);
}

it('parses a multi-entry utterance into a draft with calories from the food DB', function () {
    Http::fake([GROQ_CHAT => Http::response(groqReply(lunchAndWalk()))]);

    $res = logText('2 roti, dal and curd for lunch, then walked 30 minutes')->assertOk();

    $res->assertJsonPath('data.status', 'draft')
        ->assertJsonPath('data.source', 'text')
        ->assertJsonPath('data.timezone', 'Asia/Kolkata')
        ->assertJsonPath('data.transcript', '2 roti, dal and curd for lunch, then walked 30 minutes')
        ->assertJsonCount(2, 'data.draft.entries')
        ->assertJsonPath('data.draft.entries.0.meal_slot', 'lunch')
        ->assertJsonPath('data.draft.entries.0.food_items.0.kcal', 240)   // 2 x 120
        ->assertJsonPath('data.draft.entries.0.food_items.0.kcal_source', 'db')
        ->assertJsonPath('data.draft.entries.0.food_items.1.kcal', 150)   // 1 bowl dal
        ->assertJsonPath('data.draft.entries.0.food_items.2.kcal', 100)   // 1 bowl curd
        ->assertJsonPath('data.draft.entries.0.kcal_total', 490)
        ->assertJsonPath('data.draft.entries.0.kcal_incomplete', false)
        ->assertJsonPath('data.draft.entries.1.exercise_name', 'walking')
        ->assertJsonPath('data.draft.entries.1.duration_min', 30);

    // What we sent Groq: strict schema + the utterance + device-local "now". The key stays server side.
    Http::assertSent(function (Request $req) {
        $user = json_decode($req['messages'][1]['content'], true);

        return $req->hasHeader('Authorization', 'Bearer test-key')
            && $req['response_format']['json_schema']['strict'] === true
            && $user['utterance'] === '2 roti, dal and curd for lunch, then walked 30 minutes'
            && $user['timezone'] === 'Asia/Kolkata';
    });

    $log = VoiceLog::sole();
    expect($log->status)->toBe('draft')->and($log->user_id)->toBe($this->user->id);
});

it('flags an unknown food instead of guessing its calories', function () {
    Http::fake([GROQ_CHAT => Http::response(groqReply([
        'entries' => [entry(['meal_slot' => 'dinner', 'food_items' => [
            ['name' => 'quinoa bowl', 'qty' => 1, 'unit' => 'bowl'],
            ['name' => 'banana', 'qty' => 1, 'unit' => 'piece'],
        ]])],
        'schedule_changes' => [],
        'unclear' => [],
    ]))]);

    logText('quinoa bowl and a banana for dinner')->assertOk()
        ->assertJsonPath('data.draft.entries.0.food_items.0.food_id', null)
        ->assertJsonPath('data.draft.entries.0.food_items.0.kcal', null)
        ->assertJsonPath('data.draft.entries.0.food_items.0.kcal_source', 'unmatched')
        ->assertJsonPath('data.draft.entries.0.food_items.1.kcal', 105)
        ->assertJsonPath('data.draft.entries.0.kcal_total', 105)
        ->assertJsonPath('data.draft.entries.0.kcal_incomplete', true);
});

it('returns schedule changes and follow-up questions in the draft, then applies the change on confirm', function () {
    $this->user->schedules()->create(['type' => 'gym', 'label' => 'Gym', 'time' => '18:00', 'days' => ['mon', 'tue', 'wed', 'thu', 'fri'], 'active' => true]);
    Http::fake([GROQ_CHAT => Http::response(groqReply([
        'entries' => [],
        'schedule_changes' => [['action' => 'update', 'type' => 'gym', 'label' => 'Gym', 'time' => '07:00', 'days' => ['mon', 'wed', 'fri']]],
        'unclear' => [],
    ]))]);

    $res = logText('move my gym to 7am on monday wednesday friday')->assertOk()
        ->assertJsonCount(0, 'data.draft.entries')
        ->assertJsonPath('data.draft.schedule_changes.0.action', 'update')
        ->assertJsonPath('data.draft.schedule_changes.0.time', '07:00');

    // The user's schedule was sent as context, so the model can resolve "my gym".
    Http::assertSent(fn (Request $r) => json_decode($r['messages'][1]['content'], true)['user_schedule'][0]['label'] === 'Gym');

    $this->postJson("/api/v1/voice-logs/{$res->json('data.id')}/confirm", ['draft' => $res->json('data.draft')])
        ->assertCreated()
        ->assertJsonCount(1, 'data.saved.schedules');

    $gym = $this->user->schedules()->sole();
    expect(substr($gym->time, 0, 5))->toBe('07:00')->and($gym->days)->toBe(['mon', 'wed', 'fri']);
});

it('passes unclear questions through to the card', function () {
    Http::fake([GROQ_CHAT => Http::response(groqReply([
        'entries' => [entry(['type' => 'exercise', 'exercise_name' => 'push-up'])],
        'schedule_changes' => [],
        'unclear' => ['How many sets and reps of push-ups?'],
    ]))]);

    logText('did pushups')->assertOk()
        ->assertJsonPath('data.draft.unclear.0', 'How many sets and reps of push-ups?')
        ->assertJsonPath('data.draft.entries.0.sets', null);
});

it('returns 422 and marks the log failed when Groq fails', function (int $status, mixed $body) {
    Http::fake([GROQ_CHAT => Http::response($body, $status)]);

    logText('had something')
        ->assertUnprocessable()
        ->assertJsonPath('message', 'Could not understand that. Please edit and retry.')
        ->assertJsonPath('transcript', 'had something')
        ->assertJsonMissingPath('draft');

    expect(VoiceLog::sole()->status)->toBe('failed');
})->with([
    'upstream 500' => [500, ['error' => ['message' => 'internal']]],
    'non-JSON content' => [200, ['choices' => [['message' => ['content' => 'sorry, I cannot']]]]],
]);

it('validates the text request before calling Groq', function (array $payload, string $field) {
    Http::fake();

    $this->postJson('/api/v1/voice-logs', $payload)->assertUnprocessable()->assertJsonValidationErrors($field);

    Http::assertNothingSent();
    expect(VoiceLog::count())->toBe(0);
})->with([
    'no text or audio' => [['timezone' => 'UTC'], 'text'],
    'blank text' => [['text' => '   ', 'timezone' => 'UTC'], 'text'],
    'too long' => [['text' => str_repeat('a', 2001), 'timezone' => 'UTC'], 'text'],
    'no timezone' => [['text' => 'chai'], 'timezone'],
    'bad timezone' => [['text' => 'chai', 'timezone' => 'Mars/Base'], 'timezone'],
]);

it('accepts legacy timezone aliases phones report', function () {
    Http::fake([GROQ_CHAT => Http::response(groqReply(['entries' => [], 'schedule_changes' => [], 'unclear' => []]))]);

    logText('chai', 'Asia/Calcutta')->assertOk()->assertJsonPath('data.timezone', 'Asia/Kolkata');
});

it('requires a token', function () {
    $this->withoutToken()->postJson('/api/v1/voice-logs', ['text' => 'chai', 'timezone' => 'UTC'])
        ->assertUnauthorized();
});

it('saves an edited draft, recomputing calories and storing times in UTC', function () {
    Http::fake([GROQ_CHAT => Http::response(groqReply(lunchAndWalk()))]);
    $draftRes = logText('2 roti, dal and curd for lunch, then walked 30 minutes');
    $id = $draftRes->json('data.id');
    $draft = $draftRes->json('data.draft');

    // On the card: 3 roti instead of 2, curd removed, an egg added, client kcal tampered with.
    $draft['entries'][0]['food_items'][0]['qty'] = 3;
    $draft['entries'][0]['food_items'][0]['kcal'] = 1;
    unset($draft['entries'][0]['food_items'][2]);
    $draft['entries'][0]['food_items'] = array_values($draft['entries'][0]['food_items']);
    $draft['entries'][0]['food_items'][] = ['name' => 'Egg', 'qty' => 1, 'unit' => 'piece'];
    $draft['entries'][0]['kcal_total'] = 1;

    $this->postJson("/api/v1/voice-logs/{$id}/confirm", ['draft' => $draft])
        ->assertCreated()
        ->assertJsonPath('data.id', $id)
        ->assertJsonPath('data.status', 'confirmed')
        ->assertJsonCount(1, 'data.saved.meals')
        ->assertJsonCount(1, 'data.saved.exercises');

    $meal = $this->user->mealEntries()->with('items')->sole();
    expect($meal->meal_slot)->toBe('lunch')
        ->and((float) $meal->kcal_total)->toBe(588.0)          // 360 roti + 150 dal + 78 egg
        ->and($meal->kcal_incomplete)->toBeFalse()
        ->and($meal->items->pluck('name')->all())->toBe(['roti', 'dal', 'egg'])
        ->and($meal->logged_at->utc()->format('Y-m-d H:i'))->toBe('2026-12-14 07:30'); // 13:00 IST

    $walk = $this->user->exerciseEntries()->sole();
    expect($walk->name)->toBe('walking')->and((float) $walk->duration_min)->toBe(30.0);

    expect(VoiceLog::find($id)->status)->toBe('confirmed');
});

it('saves water and sleep entries', function () {
    Http::fake([GROQ_CHAT => Http::response(groqReply([
        'entries' => [
            entry(['type' => 'water', 'water_ml' => 500]),
            entry(['type' => 'sleep', 'sleep_hours' => 7.5]),
        ],
        'schedule_changes' => [],
        'unclear' => [],
    ]))]);
    $res = logText('slept 7 and a half hours and drank 2 glasses of water');

    $this->postJson("/api/v1/voice-logs/{$res->json('data.id')}/confirm", ['draft' => $res->json('data.draft')])
        ->assertCreated()
        ->assertJsonCount(1, 'data.saved.water')
        ->assertJsonCount(1, 'data.saved.sleep');

    expect($this->user->waterEntries()->sole()->ml)->toBe(500)
        ->and((float) $this->user->sleepEntries()->sole()->hours)->toBe(7.5);
});

it('returns 409 when the same draft is confirmed twice', function () {
    Http::fake([GROQ_CHAT => Http::response(groqReply(lunchAndWalk()))]);
    $res = logText('2 roti, dal and curd for lunch, then walked 30 minutes');
    $url = "/api/v1/voice-logs/{$res->json('data.id')}/confirm";

    $this->postJson($url, ['draft' => $res->json('data.draft')])->assertCreated();
    $this->postJson($url, ['draft' => $res->json('data.draft')])
        ->assertConflict()
        ->assertJsonPath('message', 'This log was already processed.');

    expect($this->user->mealEntries()->count())->toBe(1)
        ->and($this->user->exerciseEntries()->count())->toBe(1);
});

it('cannot confirm a log whose parse failed', function () {
    $log = VoiceLog::create(['user_id' => $this->user->id, 'source' => 'text', 'transcript' => 'x', 'status' => 'failed']);

    $this->postJson("/api/v1/voice-logs/{$log->id}/confirm", ['draft' => ['entries' => [], 'schedule_changes' => []]])
        ->assertConflict();
});

it('rejects an invalid edited draft without saving anything', function (array $entry, string $field) {
    Http::fake([GROQ_CHAT => Http::response(groqReply(lunchAndWalk()))]);
    $res = logText('2 roti, dal and curd for lunch, then walked 30 minutes');
    $draft = $res->json('data.draft');
    $draft['entries'][] = $entry;

    $this->postJson("/api/v1/voice-logs/{$res->json('data.id')}/confirm", ['draft' => $draft])
        ->assertUnprocessable()
        ->assertJsonValidationErrors($field);

    expect($this->user->mealEntries()->count())->toBe(0)
        ->and(VoiceLog::find($res->json('data.id'))->status)->toBe('draft');
})->with([
    'unknown type' => [['type' => 'smoking'], 'draft.entries.2.type'],
    'meal without items' => [['type' => 'meal', 'food_items' => []], 'draft.entries.2.food_items'],
    'item without a name' => [['type' => 'meal', 'food_items' => [['name' => '', 'qty' => 1, 'unit' => null]]], 'draft.entries.2.food_items.0.name'],
    'negative qty' => [['type' => 'meal', 'food_items' => [['name' => 'roti', 'qty' => -2, 'unit' => null]]], 'draft.entries.2.food_items.0.qty'],
    'exercise without a name' => [['type' => 'exercise', 'exercise_name' => null], 'draft.entries.2.exercise_name'],
    'water without ml' => [['type' => 'water'], 'draft.entries.2.water_ml'],
    'too much sleep' => [['type' => 'sleep', 'sleep_hours' => 30], 'draft.entries.2.sleep_hours'],
]);

it('shows confirmed entries on the local day they happened', function () {
    $this->travelTo(CarbonImmutable::parse('2026-12-14 21:00', 'Asia/Kolkata'));
    Http::fake([GROQ_CHAT => Http::response(groqReply(lunchAndWalk()))]);
    $res = logText('2 roti, dal and curd for lunch, then walked 30 minutes');
    $this->postJson("/api/v1/voice-logs/{$res->json('data.id')}/confirm", ['draft' => $res->json('data.draft')]);

    $this->getJson('/api/v1/days/today')->assertOk()
        ->assertJsonPath('data.date', '2026-12-14')
        ->assertJsonPath('data.timezone', 'Asia/Kolkata')
        ->assertJsonPath('data.totals.kcal_in', 490)
        ->assertJsonPath('data.totals.kcal_incomplete', false)
        ->assertJsonPath('data.totals.exercise_min', 30)
        ->assertJsonPath('data.meals.0.meal_slot', 'lunch')
        ->assertJsonPath('data.meals.0.logged_at', '2026-12-14T13:00:00+05:30')
        ->assertJsonPath('data.meals.0.items.0.name', 'roti')
        ->assertJsonPath('data.meals.0.items.0.qty', 2)
        ->assertJsonPath('data.exercises.0.name', 'walking');

    $this->getJson('/api/v1/days/2026-12-13')->assertOk()->assertJsonCount(0, 'data.meals');
    $this->getJson('/api/v1/days/2026-02-30')->assertUnprocessable()->assertJsonValidationErrors('date');
});

it("never shows another user's entries in the day view", function () {
    $other = User::factory()->create(['timezone' => 'Asia/Kolkata']);
    $other->waterEntries()->create(['ml' => 999, 'logged_at' => now()]);

    $this->getJson('/api/v1/days/today')->assertOk()
        ->assertJsonPath('data.totals.water_ml', 0)
        ->assertJsonCount(0, 'data.water');
});

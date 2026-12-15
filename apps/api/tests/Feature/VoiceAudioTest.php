<?php

use App\Models\User;
use App\Models\VoiceLog;
use Database\Seeders\FoodSeeder;
use Illuminate\Http\Client\Request;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Http;

/*
 * Voice path of POST /voice-logs: audio -> Groq Whisper -> transcript -> same parser as text.
 * Fixtures are real 2 s AAC/WAV files (ffmpeg), so the server's MIME sniffing is exercised for real.
 * Groq is always faked.
 */

const GROQ_STT = 'api.groq.com/openai/v1/audio/transcriptions';
const GROQ_PARSE = 'api.groq.com/openai/v1/chat/completions';

function audioFixture(string $name, string $clientMime = 'audio/mp4'): UploadedFile
{
    return new UploadedFile(base_path("tests/fixtures/audio/{$name}"), 'voice.m4a', $clientMime, null, true);
}

function parsedChai(): array
{
    return ['choices' => [['message' => ['role' => 'assistant', 'content' => json_encode([
        'entries' => [[
            'type' => 'meal', 'logged_at' => null, 'meal_slot' => 'snack',
            'food_items' => [['name' => 'chai', 'qty' => 1, 'unit' => 'cup']],
            'exercise_name' => null, 'duration_min' => null, 'distance_km' => null, 'sets' => null,
            'reps' => null, 'weight_kg' => null, 'water_ml' => null, 'sleep_hours' => null, 'note' => null,
        ]],
        'schedule_changes' => [],
        'unclear' => [],
    ])]]]];
}

beforeEach(function () {
    config(['groq.api_key' => 'test-key']);
    $this->seed(FoodSeeder::class);
    $this->user = User::factory()->create(['timezone' => 'Asia/Kolkata']);
    $this->withToken($this->user->createToken('phone')->plainTextToken);
});

function sendAudio(UploadedFile $file, array $extra = [])
{
    return test()->post('/api/v1/voice-logs', ['audio' => $file, 'timezone' => 'Asia/Kolkata'] + $extra, ['Accept' => 'application/json']);
}

it('transcribes audio, parses the transcript and returns a voice draft', function (string $fixture) {
    Http::fake([
        GROQ_STT => Http::response(['text' => ' Ek cup chai pi. ']),
        GROQ_PARSE => Http::response(parsedChai()),
    ]);

    sendAudio(audioFixture($fixture), ['language' => 'hi'])->assertOk()
        ->assertJsonPath('data.source', 'voice')
        ->assertJsonPath('data.transcript', 'Ek cup chai pi.')
        ->assertJsonPath('data.draft.entries.0.food_items.0.name', 'chai')
        ->assertJsonPath('data.draft.entries.0.food_items.0.kcal', 80);

    // Whisper got the file, the model, the vocabulary prompt and the language hint.
    Http::assertSent(fn (Request $r) => str_contains($r->url(), 'audio/transcriptions')
        && $r->isMultipart()
        && collect($r->data())->contains(fn ($p) => $p['name'] === 'file' && $p['filename'] === 'voice.m4a')
        && collect($r->data())->contains(fn ($p) => $p['name'] === 'language' && $p['contents'] === 'hi')
        && collect($r->data())->contains(fn ($p) => $p['name'] === 'model' && $p['contents'] === config('groq.stt_model')));
    // ...and the parser got the transcript, not the audio.
    Http::assertSent(fn (Request $r) => str_contains($r->url(), 'chat/completions')
        && json_decode($r['messages'][1]['content'], true)['utterance'] === 'Ek cup chai pi.');

    expect(VoiceLog::sole())->source->toBe('voice')->status->toBe('draft');
})->with([
    'iOS m4a (sniffs audio/x-m4a)' => ['ios-m4a-brand.m4a'],
    'Android m4a (sniffs video/mp4)' => ['android-isom-brand.m4a'],
    'wav (sniffs audio/x-wav)' => ['tone.wav'],
]);

it('confirms a voice draft like a text one', function () {
    Http::fake([
        GROQ_STT => Http::response(['text' => 'one cup of chai']),
        GROQ_PARSE => Http::response(parsedChai()),
    ]);
    $res = sendAudio(audioFixture('ios-m4a-brand.m4a'));

    $this->postJson("/api/v1/voice-logs/{$res->json('data.id')}/confirm", ['draft' => $res->json('data.draft')])
        ->assertCreated();

    expect($this->user->mealEntries()->sole()->meal_slot)->toBe('snack');
});

it('returns 422 and skips the parse when nothing was heard', function (array $sttReply, int $status) {
    Http::fake([GROQ_STT => Http::response($sttReply, $status), GROQ_PARSE => Http::response(parsedChai())]);

    sendAudio(audioFixture('ios-m4a-brand.m4a'))
        ->assertUnprocessable()
        ->assertJsonPath('message', "Couldn't hear that. Try again closer to the mic, or type it.")
        ->assertJsonPath('transcript', '');

    Http::assertNotSent(fn (Request $r) => str_contains($r->url(), 'chat/completions'));
    expect(VoiceLog::sole())->status->toBe('failed')->source->toBe('voice');
})->with([
    'empty transcript' => [['text' => '  '], 200],
    'whisper silence phrase' => [['text' => 'Thank you.'], 200],
    'whisper silence phrase 2' => [['text' => 'Thanks for watching!'], 200],
    'groq error' => [['error' => ['message' => 'bad audio']], 400],
]);

it('rejects files that are not audio, and oversized ones, before calling Groq', function (UploadedFile $file) {
    Http::fake();

    sendAudio($file)->assertUnprocessable()->assertJsonValidationErrors('audio');

    Http::assertNothingSent();
    expect(VoiceLog::count())->toBe(0);
})->with([
    'pdf named .m4a' => function () {
        $path = tempnam(sys_get_temp_dir(), 'pdf');
        file_put_contents($path, "%PDF-1.4\n1 0 obj << /Type /Catalog >> endobj\ntrailer << /Root 1 0 R >>\n%%EOF\n");

        return new UploadedFile($path, 'voice.m4a', 'audio/mp4', null, true); // real sniffing: application/pdf
    },
    'too big' => fn () => UploadedFile::fake()->create('voice.m4a', 10241, 'audio/mp4'),
]);

it('still accepts a normal sentence that happens to contain thank you', function () {
    Http::fake([GROQ_STT => Http::response(['text' => 'Thank you, I had chai']), GROQ_PARSE => Http::response(parsedChai())]);

    sendAudio(audioFixture('ios-m4a-brand.m4a'))->assertOk();
});

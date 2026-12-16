<?php

use App\Models\Food;
use App\Models\User;
use App\Services\VoiceLog\FoodMatcher;
use App\Services\VoiceLog\FoodSearch;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;

beforeEach(fn () => $this->seed());

it('folds spellings, plurals and transliterations to one key', function () {
    expect(FoodSearch::key('Daal'))->toBe(FoodSearch::key('dal'))
        ->and(FoodSearch::key('palak panir'))->toBe(FoodSearch::key('palak paneer'))
        ->and(FoodSearch::key('sabji'))->toBe(FoodSearch::key('sabzi'))
        ->and(FoodSearch::key('IDLY!'))->toBe(FoodSearch::key('idli'))
        ->and(FoodSearch::key('chapatis'))->toBe(FoodSearch::key('chapati'))
        ->and(FoodSearch::key('poori'))->toBe(FoodSearch::key('puri'))
        ->and(FoodSearch::key('chaas'))->not->toBe(FoodSearch::key('cha'));
});

it('matches spelling variants like the exact name, with calories', function (string $said, string $food) {
    $m = app(FoodMatcher::class)->match($said, 1, null);
    expect($m['source'])->toBe('db')
        ->and($m['food_id'])->toBe(Food::where('name', $food)->value('id'))
        ->and($m['suggestion'])->toBeNull();
})->with([
    ['daal', 'dal'], ['palak panir', 'palak paneer'], ['sabji', 'mixed veg'], ['idly', 'idli'],
    ['dal makhni', 'dal makhani'], ['paneer buter masala', 'paneer butter masala'], ['chhole', 'chole'],
]);

it('only suggests a near miss: never saves it, and gives its calories for the same amount', function () {
    $m = app(FoodMatcher::class)->match('biriyani', 2, 'plate');
    expect($m['source'])->toBe('unmatched')->and($m['food_id'])->toBeNull()->and($m['kcal'])->toBeNull()
        ->and($m['suggestion'])->toBe(['name' => 'biryani', 'kcal' => 900.0]);

    expect(app(FoodMatcher::class)->match('chiken curry', 1, 'bowl')['suggestion']['name'])->toBe('chicken curry');
});

it('suggests nothing for unknown foods, short words, or a tie between two foods', function (string $said) {
    $m = app(FoodMatcher::class)->match($said, 1, null);
    expect($m['food_id'])->toBeNull()->and($m['suggestion'])->toBeNull();
})->with(['sushi', 'mango shake', 'xy', 'coffe']); // coffe: as close to "chole" as to "coffee"

it('never uses a key that two foods share', function () {
    Food::create(['name' => 'testfood a', 'aliases' => ['kaju'], 'kcal_per_serving' => 10, 'source' => 'manual']);
    Food::create(['name' => 'testfood b', 'aliases' => ['kaaju'], 'kcal_per_serving' => 20, 'source' => 'manual']);

    $r = app(FoodSearch::class)->resolve('kajoo');
    expect($r['food'])->toBeNull()->and($r['suggestion']?->name)->not->toStartWith('testfood');
});

it('shares no key between two seeded foods', function () {
    $owners = [];
    foreach (Food::all() as $f) {
        foreach ([$f->name, ...($f->aliases ?? [])] as $t) {
            $owners[FoodSearch::key($t)][$f->name] = true;
        }
    }
    expect(array_keys(array_filter($owners, fn ($o) => count($o) > 1)))->toBe([]);
});

it('returns the suggestion in the parsed draft, and a confirm still saves the name as said', function () {
    config(['groq.api_key' => 'test-key']);
    Http::fake(['api.groq.com/*' => Http::response(['choices' => [['message' => ['content' => json_encode([
        'entries' => [[
            'type' => 'meal', 'logged_at' => null, 'meal_slot' => 'lunch',
            'food_items' => [['name' => 'biriyani', 'qty' => 1, 'unit' => 'plate'], ['name' => 'daal', 'qty' => 1, 'unit' => 'bowl']],
            'exercise_name' => null, 'duration_min' => null, 'distance_km' => null, 'sets' => null, 'reps' => null,
            'weight_kg' => null, 'water_ml' => null, 'sleep_hours' => null, 'note' => null,
        ]],
        'schedule_changes' => [], 'unclear' => [],
    ])]]]])]);
    $this->withToken(User::factory()->create()->createToken('phone')->plainTextToken);

    $res = $this->postJson('/api/v1/voice-logs', ['text' => 'biriyani and daal for lunch', 'timezone' => 'Asia/Kolkata'])->assertOk();
    $items = $res->json('data.draft.entries.0.food_items');
    expect($items[0])->toMatchArray(['food_id' => null, 'kcal_source' => 'unmatched', 'suggestion' => ['name' => 'biryani', 'kcal' => 450.0]])
        ->and($items[1])->toMatchArray(['kcal_source' => 'db', 'kcal' => 150.0, 'suggestion' => null]);

    // Ignoring the suggestion keeps the food unknown (never guessed); "daal" is saved as matched dal.
    $this->postJson("/api/v1/voice-logs/{$res->json('data.id')}/confirm", ['draft' => $res->json('data.draft')])->assertCreated();
    $saved = DB::table('meal_items')->orderBy('id')->get(['name', 'food_id', 'kcal']);
    expect($saved[0]->food_id)->toBeNull()->and($saved[0]->name)->toBe('biriyani')
        ->and($saved[1]->food_id)->toBe(Food::where('name', 'dal')->value('id'))->and((float) $saved[1]->kcal)->toBe(150.0);
});

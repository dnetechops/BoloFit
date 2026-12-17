<?php

use App\Models\Food;
use App\Models\OwnFood;
use App\Models\User;
use App\Services\Admin\AdminStats;
use App\Services\VoiceLog\FoodMatcher;
use Database\Seeders\FoodSeeder;
use Illuminate\Support\Facades\Http;

/* M26: "Add calories for this food". The user's own numbers, used only for their own logs. */

beforeEach(function () {
    // Midday in India, so "an hour ago" is still today (failed in the hour after IST midnight).
    $this->travelTo(now()->parse('2026-12-15 06:30:00', 'UTC'));
    $this->seed(FoodSeeder::class);
    $this->user = User::factory()->create(['timezone' => 'Asia/Kolkata']);
    $this->withToken($this->user->createToken('phone')->plainTextToken);
});

function ownFoodMeal(User $u, array $items, int $kcal = 240, bool $incomplete = true)
{
    $m = $u->mealEntries()->create(['meal_slot' => 'lunch', 'logged_at' => now()->subHour(), 'kcal_total' => $kcal, 'kcal_incomplete' => $incomplete]);
    foreach ($items as [$name, $qty, $unit, $kcalItem]) {
        $m->items()->create(['name' => $name, 'qty' => $qty, 'unit' => $unit, 'kcal' => $kcalItem,
            'food_id' => $kcalItem === null ? null : Food::where('name', $name)->value('id')]);
    }

    return $m;
}

it('saves calories for an unknown food and fills that food in saved meals', function () {
    $meal = ownFoodMeal($this->user, [['roti', 2, 'piece', 240], ['thepla', 2, null, null]]);
    $other = ownFoodMeal($this->user, [['thepla', 1, 'plate', null]]);        // another unit: left alone
    $theirs = ownFoodMeal(User::factory()->create(), [['thepla', 2, null, null]]); // someone else's

    $this->postJson('/api/v1/my-foods', ['name' => '  Thepla ', 'kcal' => 120])
        ->assertCreated()
        ->assertJsonPath('data.name', 'thepla')
        ->assertJsonPath('data.unit', null)
        ->assertJsonPath('data.kcal', 120)
        ->assertJsonPath('data.per_100', false)
        ->assertJsonPath('meta.meals_updated', 1);

    $meal->refresh()->load('items');
    expect((float) $meal->kcal_total)->toEqual(480)
        ->and($meal->kcal_incomplete)->toBeFalsy()
        ->and((float) $meal->items[1]->kcal)->toEqual(240)
        ->and($other->items()->first()->kcal)->toBeNull()
        ->and($theirs->items()->first()->kcal)->toBeNull();

    // The day shows it, marked as the user's own number.
    $day = $this->getJson('/api/v1/days/today')->assertOk()->json('data.meals');
    $items = collect($day)->firstWhere('id', $meal->id)['items'];
    expect(array_column($items, 'kcal_source'))->toBe(['db', 'own']);

    // Same name (another spelling of it) + unit replaces the value: 200, not a second row.
    $this->postJson('/api/v1/my-foods', ['name' => 'theplas', 'kcal' => 100])->assertOk()->assertJsonPath('meta.meals_updated', 0);
    expect(OwnFood::count())->toBe(1)->and(OwnFood::first()->kcal)->toEqual(100.0);
});

it('counts the user\'s own number in new logs, edits and usual meals; shared foods still win', function () {
    $this->postJson('/api/v1/my-foods', ['name' => 'thepla', 'kcal' => 120])->assertCreated();
    $this->postJson('/api/v1/my-foods', ['name' => 'roti', 'unit' => 'piece', 'kcal' => 999])->assertCreated();
    $this->postJson('/api/v1/my-foods', ['name' => 'makhana', 'unit' => 'g', 'kcal' => 350])->assertCreated()
        ->assertJsonPath('data.per_100', true);

    $matcher = app(FoodMatcher::class);
    $this->getJson('/api/v1/my-foods'); // signs the test client in for the matcher below
    expect($matcher->match('thepla', 3, null))->toMatchArray(['kcal' => 360.0, 'source' => 'own', 'food_id' => null])
        ->and($matcher->match('makhana', 30, 'g'))->toMatchArray(['kcal' => 105.0, 'source' => 'own'])
        ->and($matcher->match('roti', 2, 'piece')['source'])->toBe('db')         // shared value wins
        ->and($matcher->match('thepla', 1, 'plate')['source'])->toBe('unmatched'); // other unit: unknown

    // Editing a saved meal uses it too.
    $meal = ownFoodMeal($this->user, [['dal', 1, 'bowl', 150]], 150, false);
    $this->patchJson("/api/v1/meals/{$meal->id}", ['items' => [['name' => 'thepla', 'qty' => 2], ['name' => 'dal', 'qty' => 1, 'unit' => 'bowl']]])
        ->assertOk()->assertJsonPath('data.kcal_total', 390)->assertJsonPath('data.kcal_incomplete', false)
        ->assertJsonPath('data.items.0.kcal_source', 'own');
});

it('fills the draft card from a typed or spoken log', function () {
    config(['groq.api_key' => 'test-key']);
    $this->postJson('/api/v1/my-foods', ['name' => 'thepla', 'kcal' => 120])->assertCreated();
    $meal = ['type' => 'meal', 'logged_at' => '2026-12-14T13:00', 'meal_slot' => 'lunch',
        'food_items' => [['name' => 'thepla', 'qty' => 2, 'unit' => null]],
        'exercise_name' => null, 'duration_min' => null, 'distance_km' => null, 'sets' => null,
        'reps' => null, 'weight_kg' => null, 'water_ml' => null, 'sleep_hours' => null, 'note' => null];
    Http::fake(['api.groq.com/*' => Http::response(['choices' => [['index' => 0, 'finish_reason' => 'stop',
        'message' => ['role' => 'assistant', 'content' => json_encode(['entries' => [$meal], 'schedule_changes' => [], 'unclear' => []])]]],
        'usage' => ['prompt_tokens' => 1, 'completion_tokens' => 1, 'total_tokens' => 2]])]);

    $res = $this->postJson('/api/v1/voice-logs', ['text' => '2 thepla for lunch', 'timezone' => 'Asia/Kolkata'])->assertOk();
    expect($res->json('data.draft.entries.0.food_items.0'))->toMatchArray(['kcal' => 240, 'kcal_source' => 'own'])
        ->and($res->json('data.draft.entries.0.kcal_incomplete'))->toBeFalse();
});

it('keeps each user\'s foods private', function () {
    $mine = OwnFood::create(['user_id' => $this->user->id, 'name' => 'thepla', 'name_key' => 'tepla', 'unit' => '', 'kcal' => 120]);
    $theirs = OwnFood::create(['user_id' => User::factory()->create()->id, 'name' => 'khakhra', 'name_key' => 'kakra', 'unit' => '', 'kcal' => 90]);

    expect($this->getJson('/api/v1/my-foods')->assertOk()->json('data'))->toHaveCount(1)
        ->and($this->getJson('/api/v1/my-foods')->json('data.0.name'))->toBe('thepla');
    expect(app(FoodMatcher::class)->match('khakhra', 1, null)['source'])->toBe('unmatched');

    $this->deleteJson("/api/v1/my-foods/{$theirs->id}")->assertNotFound();
    $this->deleteJson("/api/v1/my-foods/{$mine->id}")->assertNoContent();
    expect(OwnFood::count())->toBe(1);
});

it('keeps saved calories when a food is deleted', function () {
    $meal = ownFoodMeal($this->user, [['thepla', 2, null, null]], 0);
    $id = $this->postJson('/api/v1/my-foods', ['name' => 'thepla', 'kcal' => 120])->json('data.id');
    $this->deleteJson("/api/v1/my-foods/{$id}")->assertNoContent();
    expect((float) $meal->items()->first()->kcal)->toEqual(240.0);
});

it('validates input and needs a login', function () {
    $this->postJson('/api/v1/my-foods', ['name' => '!!', 'kcal' => -1])->assertUnprocessable()
        ->assertJsonValidationErrors(['name', 'kcal']);
    $this->postJson('/api/v1/my-foods', ['name' => 'thepla', 'kcal' => 6000])->assertJsonValidationErrors(['kcal']);
    $this->postJson('/api/v1/my-foods', ['name' => 'thepla'])->assertJsonValidationErrors(['kcal']);

    app('auth')->forgetGuards();
    $this->withHeaders(['Authorization' => ''])->getJson('/api/v1/my-foods')->assertUnauthorized();
});

it('is in the export, goes with the account, and admin sees counts only', function () {
    $this->postJson('/api/v1/my-foods', ['name' => 'thepla', 'kcal' => 120])->assertCreated();
    $this->getJson('/api/v1/me/export')->assertOk()->assertJsonPath('data.own_foods.0.name', 'thepla');

    $s = app(AdminStats::class)->overview();
    expect($s['own_foods'])->toBe(1)->and($s['own_food_users'])->toBe(1);

    $this->user->delete();
    expect(OwnFood::count())->toBe(0);
});

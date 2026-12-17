<?php

use App\Models\OwnFood;
use App\Models\User;
use App\Services\Nutrition\Portions;
use App\Services\VoiceLog\FoodMatcher;
use Database\Seeders\FoodSeeder;

/* M27: household portions. Sizes in Portions::SIZES; unknown units stay unknown. */

beforeEach(function () {
    $this->seed(FoodSeeder::class);
    $this->m = app(FoodMatcher::class);
});

it('reads spellings, plurals and Hindi names of units', function () {
    expect(Portions::canonical('Katoris'))->toBe(['katori', 1.0])
        ->and(Portions::canonical(' vati '))->toBe(['katori', 1.0])
        ->and(Portions::canonical('small bowl'))->toBe(['katori', 1.0])
        ->and(Portions::canonical('pcs'))->toBe(['piece', 1.0])
        ->and(Portions::canonical('Tablespoons'))->toBe(['tbsp', 1.0])
        ->and(Portions::canonical('kg'))->toBe(['g', 1000.0])
        ->and(Portions::canonical('litre'))->toBe(['ml', 1000.0])
        ->and(Portions::canonical('half plate'))->toBe(['plate', 0.5])
        ->and(Portions::canonical('serving'))->toBe([null, 1.0])
        ->and(Portions::canonical(null))->toBe([null, 1.0])
        ->and(Portions::canonical('handful'))->toBe(['handful', 1.0]);
});

it('converts between bowls, katoris, plates and cups by size', function () {
    // dal: 150 kcal per bowl (200 g); katori 150 g, plate 300 g, cup 240 ml.
    expect($this->m->match('dal', 1, 'bowl')['kcal'])->toEqual(150.0)
        ->and($this->m->match('dal', 1, 'katori')['kcal'])->toEqual(112.5)
        ->and($this->m->match('dal', 2, 'katoris')['kcal'])->toEqual(225.0)
        ->and($this->m->match('dal', 1, 'cup')['kcal'])->toEqual(180.0)
        ->and($this->m->match('dal', 1, 'plate')['kcal'])->toEqual(225.0)
        // biryani: 450 per plate.
        ->and($this->m->match('biryani', 1, 'half plate')['kcal'])->toEqual(225.0)
        ->and($this->m->match('biryani', 1, 'bowl')['kcal'])->toEqual(300.0);
});

it('uses kcal per 100 g for weights and for containers of count foods', function () {
    expect($this->m->match('rice', 150, 'g')['kcal'])->toEqual(195.0)
        ->and($this->m->match('rice', 0.5, 'kg')['kcal'])->toEqual(650.0)
        ->and($this->m->match('paneer', 1, 'katori')['kcal'])->toEqual(397.5) // 150 g x 265 / 100
        ->and($this->m->match('paneer', 2, 'pieces')['kcal'])->toEqual(160.0);
});

it('uses the food\'s own serving for no unit or "serving", and never guesses an unknown unit', function () {
    expect($this->m->match('dal', 2, null)['kcal'])->toEqual(300.0)
        ->and($this->m->match('dal', 1, 'serving')['kcal'])->toEqual(150.0)
        ->and($this->m->match('roti', 2, 'nos')['kcal'])->toEqual(240.0);

    // Before M27 any unit counted as one serving. Now: unknown, flagged, never guessed.
    $handful = $this->m->match('dal', 1, 'handful');
    expect($handful['kcal'])->toBeNull()->and($handful['source'])->toBe('unmatched')->and($handful['food_id'])->not->toBeNull();
    expect($this->m->match('roti', 1, 'katori')['kcal'])->toEqual(445.5); // 150 g x 297 / 100: weight known
});

it('converts the user\'s own numbers too, and stores 1 kg as per 100 g', function () {
    $user = User::factory()->create();
    $this->withToken($user->createToken('phone')->plainTextToken);

    $this->postJson('/api/v1/my-foods', ['name' => 'thepla', 'unit' => 'katoris', 'kcal' => 150])->assertCreated()
        ->assertJsonPath('data.unit', 'katori');
    $this->postJson('/api/v1/my-foods', ['name' => 'chikki', 'unit' => 'kg', 'kcal' => 5000])->assertCreated()
        ->assertJsonPath('data.unit', 'g')->assertJsonPath('data.kcal', 500)->assertJsonPath('data.per_100', true);
    $this->postJson('/api/v1/my-foods', ['name' => 'handvo', 'unit' => 'half plate', 'kcal' => 200])->assertCreated()
        ->assertJsonPath('data.unit', 'plate')->assertJsonPath('data.kcal', 400);
    expect(OwnFood::count())->toBe(3);

    $this->getJson('/api/v1/my-foods'); // signs the client in for the matcher
    $m = app(FoodMatcher::class);
    expect($m->match('thepla', 1, 'vati'))->toMatchArray(['kcal' => 150.0, 'source' => 'own'])
        ->and($m->match('thepla', 1, 'bowl')['kcal'])->toEqual(200.0)       // 200 g / 150 g x 150
        ->and($m->match('chikki', 30, 'g')['kcal'])->toEqual(150.0)
        ->and($m->match('chikki', 1, 'tbsp')['kcal'])->toEqual(75.0)       // 15 g
        ->and($m->match('thepla', 2, 'pieces')['source'])->toBe('unmatched'); // pieces have no size
});

it('prices a typed katori log end to end', function () {
    $user = User::factory()->create(['timezone' => 'Asia/Kolkata']);
    $this->withToken($user->createToken('phone')->plainTextToken);
    $meal = $user->mealEntries()->create(['meal_slot' => 'lunch', 'logged_at' => now()->subHour(), 'kcal_total' => 0, 'kcal_incomplete' => true]);

    $this->patchJson("/api/v1/meals/{$meal->id}", ['items' => [
        ['name' => 'dal', 'qty' => 1, 'unit' => 'katori'],
        ['name' => 'rice', 'qty' => 1, 'unit' => 'Katori'],
        ['name' => 'curd', 'qty' => 1, 'unit' => 'handful'],
    ]])->assertOk()
        ->assertJsonPath('data.kcal_total', 266)          // 112.5 + 153.75 (rice 205 per bowl)
        ->assertJsonPath('data.kcal_incomplete', true)
        ->assertJsonPath('data.items.1.unit', 'katori');
});

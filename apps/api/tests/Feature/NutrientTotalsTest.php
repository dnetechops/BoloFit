<?php

use App\Models\Food;
use App\Models\User;
use Carbon\CarbonImmutable;

beforeEach(function () {
    // Tuesday 15 Dec 2026, 10:00 in India. The week is Mon 14 - Sun 20.
    $this->travelTo(CarbonImmutable::parse('2026-12-15T10:00:00+05:30'));
    $this->user = User::factory()->create(['timezone' => 'Asia/Kolkata']);
    $this->withToken($this->user->createToken('phone')->plainTextToken);

    $food = fn (string $name, float $per100, float $serving, array $n) => Food::create([
        'name' => $name, 'kcal_per_100' => $per100, 'kcal_per_serving' => $serving, 'serving_unit' => 'piece', 'source' => 'usda',
    ] + $n);
    $this->salmon = $food('salmon', 208, 176.8, ['vitamin_d_mcg' => 13.1, 'iron_mg' => 0.34]);
    $this->egg = $food('egg', 155, 78, ['vitamin_d_mcg' => 2.2, 'iron_mg' => 1.19]);
    $this->biryani = $food('biryani', 180, 450, []); // a dish: no values, never guessed
});

function nutrientMeal(User $u, string $at, array $items)
{
    $m = $u->mealEntries()->create(['meal_slot' => 'lunch', 'logged_at' => $at, 'kcal_total' => collect($items)->sum('kcal'), 'kcal_incomplete' => false]);
    foreach ($items as $i) {
        $m->items()->create($i + ['qty' => 1, 'unit' => 'piece']);
    }

    return $m;
}

it('sums micronutrients from the grams each item stands for', function () {
    nutrientMeal($this->user, '2026-12-15 03:00:00', [
        ['food_id' => $this->salmon->id, 'name' => 'salmon', 'kcal' => 176.8],          // 85 g
        ['food_id' => $this->egg->id, 'name' => 'egg', 'kcal' => 156],                   // 2 eggs, 100.6 g
    ]);

    $res = $this->getJson('/api/v1/dashboard/today')->assertOk();
    $d = collect($res->json('data.nutrients'))->keyBy('key');

    expect($d->keys()->all())->toBe(['vitamin_d', 'vitamin_b12', 'folate', 'iron', 'calcium'])
        ->and($d['vitamin_d'])->toMatchArray(['name' => 'Vitamin D', 'unit' => 'µg', 'amount' => 13.35, 'foods_counted' => 2, 'foods_total' => 2])
        ->and($d['iron']['amount'])->toBe(1.49)
        // Nobody's foods had B12 here: 0 of 2 counted, so the app shows "no data", not "0".
        ->and($d['vitamin_b12'])->toMatchArray(['amount' => 0, 'foods_counted' => 0, 'foods_total' => 2]);
});

it('counts only the foods it knows and says how many', function () {
    nutrientMeal($this->user, '2026-12-15 03:00:00', [
        ['food_id' => $this->salmon->id, 'name' => 'salmon', 'kcal' => 176.8],
        ['food_id' => $this->biryani->id, 'name' => 'biryani', 'kcal' => 450],
        ['food_id' => null, 'name' => 'grandma special', 'kcal' => null],
        ['food_id' => $this->egg->id, 'name' => 'egg', 'kcal' => null], // unit we couldn't convert
    ]);

    $d = collect($this->getJson('/api/v1/days/2026-12-15')->assertOk()->json('data.nutrients'))->keyBy('key');

    expect($d['vitamin_d'])->toMatchArray(['amount' => 11.14, 'foods_counted' => 1, 'foods_total' => 4]);
});

it('returns zero foods on an empty day', function () {
    $d = collect($this->getJson('/api/v1/dashboard/today')->assertOk()->json('data.nutrients'))->keyBy('key');

    expect($d['iron'])->toMatchArray(['amount' => 0, 'foods_counted' => 0, 'foods_total' => 0]);
});

it('averages the week over days with meals and flags gaps', function () {
    nutrientMeal($this->user, '2026-12-14 07:00:00', [['food_id' => $this->salmon->id, 'name' => 'salmon', 'kcal' => 176.8]]);
    nutrientMeal($this->user, '2026-12-15 03:00:00', [['food_id' => null, 'name' => 'thali', 'kcal' => null]]);

    $w = collect($this->getJson('/api/v1/weeks/today')->assertOk()->json('data.nutrient_averages'))->keyBy('key');

    expect($w['vitamin_d'])->toBe(['key' => 'vitamin_d', 'name' => 'Vitamin D', 'unit' => 'µg', 'amount' => 5.57, 'incomplete' => true]);
});

it('has no week average without meals', function () {
    $w = collect($this->getJson('/api/v1/weeks/today')->assertOk()->json('data.nutrient_averages'))->keyBy('key');

    expect($w['calcium'])->toMatchArray(['amount' => null, 'incomplete' => false]);
});

it('only counts my own meals', function () {
    $other = User::factory()->create(['timezone' => 'Asia/Kolkata']);
    nutrientMeal($other, '2026-12-15 03:00:00', [['food_id' => $this->salmon->id, 'name' => 'salmon', 'kcal' => 176.8]]);

    $d = collect($this->getJson('/api/v1/dashboard/today')->json('data.nutrients'))->keyBy('key');
    expect($d['vitamin_d']['foods_total'])->toBe(0);
});

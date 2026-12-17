<?php

use App\Models\Food;
use App\Models\User;
use App\Services\Nutrition\NutrientCatalog;
use Carbon\CarbonImmutable;
use Database\Seeders\DishRecipeSeeder;
use Database\Seeders\FoodSeeder;
use Database\Seeders\UsdaFoodSeeder;

/* M32: protein, carbs and fat. Same rules as micronutrients: amounts only, unknown never guessed. */

beforeEach(function () {
    $this->travelTo(CarbonImmutable::parse('2026-12-15T10:00:00+05:30'));
    $this->user = User::factory()->create(['timezone' => 'Asia/Kolkata']);
    $this->withToken($this->user->createToken('phone')->plainTextToken);
    $food = fn (string $name, float $per100, array $n) => Food::create([
        'name' => $name, 'kcal_per_100' => $per100, 'kcal_per_serving' => $per100, 'serving_unit' => 'piece', 'source' => 'usda',
    ] + $n);
    $this->egg = $food('egg', 155, ['protein_g' => 12.58, 'carbs_g' => 1.12, 'fat_g' => 10.61]);
    $this->rice = $food('rice', 130, ['protein_g' => 2.69, 'carbs_g' => 28.17, 'fat_g' => 0.28]);
    $this->biryani = $food('biryani', 180, []);
});

function macroMeal(User $u, string $at, array $items)
{
    $m = $u->mealEntries()->create(['meal_slot' => 'lunch', 'logged_at' => $at, 'kcal_total' => collect($items)->sum('kcal'), 'kcal_incomplete' => false]);
    foreach ($items as $i) {
        $m->items()->create($i + ['qty' => 1, 'unit' => 'piece']);
    }

    return $m;
}

it('totals protein, carbs and fat on Today and the day, counting only known foods', function () {
    macroMeal($this->user, '2026-12-15 03:00:00', [
        ['food_id' => $this->egg->id, 'name' => 'egg', 'kcal' => 155],      // 100 g
        ['food_id' => $this->rice->id, 'name' => 'rice', 'kcal' => 260],    // 200 g
        ['food_id' => $this->biryani->id, 'name' => 'biryani', 'kcal' => 450], // no macros: not guessed
    ]);

    $today = collect($this->getJson('/api/v1/dashboard/today')->assertOk()->json('data.macros'))->keyBy('key');
    expect($today->keys()->all())->toBe(['protein', 'carbs', 'fat'])
        ->and($today['protein'])->toMatchArray(['name' => 'Protein', 'unit' => 'g', 'amount' => 17.96, 'foods_counted' => 2, 'foods_total' => 3])
        ->and($today['carbs']['amount'])->toBe(57.46)
        ->and($today['fat']['amount'])->toBe(11.17);

    $day = collect($this->getJson('/api/v1/days/2026-12-15')->assertOk()->json('data.macros'))->keyBy('key');
    expect($day['protein']['amount'])->toBe(17.96);
});

it('averages macros over the days with meals in the week', function () {
    macroMeal($this->user, '2026-12-14 03:00:00', [['food_id' => $this->egg->id, 'name' => 'egg', 'kcal' => 155]]);
    macroMeal($this->user, '2026-12-15 03:00:00', [['food_id' => $this->biryani->id, 'name' => 'biryani', 'kcal' => 450]]);

    $w = collect($this->getJson('/api/v1/weeks/2026-12-15')->assertOk()->json('data.macro_averages'))->keyBy('key');
    expect($w['protein'])->toMatchArray(['key' => 'protein', 'unit' => 'g', 'amount' => 6.29, 'incomplete' => true]);
});

it('fills macros from USDA and recipes, adding up to each food\'s own calories', function () {
    $this->seed([FoodSeeder::class, UsdaFoodSeeder::class, DishRecipeSeeder::class]);

    foreach (['roti', 'dal', 'egg', 'idli', 'paneer', 'chicken curry'] as $name) {
        $f = Food::where('name', $name)->first();
        expect($f->protein_g)->not->toBeNull("{$name} protein");
        $energy = 4 * $f->protein_g + 4 * $f->carbs_g + 9 * $f->fat_g;
        // Atwater factors are approximate (fibre, alcohol): within 10 %.
        expect(abs($energy - $f->kcal_per_100) / $f->kcal_per_100)->toBeLessThan(0.1, $name);
    }
    // Foods with no source stay unknown.
    expect(Food::where('name', 'pizza')->value('protein_g'))->toBeNull();
});

it('scales source macros to the food\'s kcal and leaves the rest alone', function () {
    $v = NutrientCatalog::scaleMacros(['kcal' => 100, 'protein_g' => 10, 'carbs_g' => null, 'iron_mg' => 2], 150);
    expect($v)->toBe(['kcal' => 100, 'protein_g' => 15.0, 'carbs_g' => null, 'iron_mg' => 2])
        ->and(NutrientCatalog::scaleMacros(['kcal' => 0, 'protein_g' => 1], 150)['protein_g'])->toBe(1);
});

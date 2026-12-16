<?php

use App\Models\Food;
use App\Models\User;
use App\Services\Nutrition\DishRecipes;
use App\Services\Nutrition\NutrientTotals;
use App\Services\VoiceLog\FoodMatcher;

function recipeCalc(): DishRecipes
{
    $none = ['vitamin_d_mcg' => 0, 'vitamin_b12_mcg' => 0, 'folate_mcg' => 0, 'calcium_mg' => 0];

    return new DishRecipes(
        ['dal' => 1, 'water' => null, 'mystery' => 2],
        [
            1 => ['kcal' => 120, 'iron_mg' => 1.2] + $none,
            2 => ['kcal' => 50, 'iron_mg' => null] + $none,
        ],
    );
}

it('adds up ingredients per 100 g of the cooked dish', function () {
    $p = recipeCalc()->per100(['ingredients' => ['dal' => 300, 'water' => 100]]);
    expect($p['kcal'])->toBe(90.0)->and($p['iron_mg'])->toBe(0.9); // 360 kcal and 3.6 mg in 400 g

    // A given yield (water cooked off) concentrates it.
    expect(recipeCalc()->per100(['yield' => 300, 'ingredients' => ['dal' => 300, 'water' => 100]])['iron_mg'])->toBe(1.2);
});

it('never guesses: one ingredient without a value leaves the dish without it', function () {
    $p = recipeCalc()->per100(['ingredients' => ['dal' => 100, 'mystery' => 5]]);
    expect($p['iron_mg'])->toBeNull()->and($p['kcal'])->not->toBeNull();

    expect(fn () => recipeCalc()->per100(['ingredients' => ['unicorn' => 5]]))->toThrow(InvalidArgumentException::class);
});

it('has USDA values for every ingredient and plausible kcal for every existing dish', function () {
    $this->seed();
    $data = require database_path('data/dish_recipes.php');
    $calc = DishRecipes::fromData();

    foreach ($data['existing'] as $name => $recipe) {
        $food = Food::where('name', $name)->firstOrFail(); // a dish FoodSeeder knows
        $ratio = $calc->per100($recipe)['kcal'] / (float) $food->kcal_per_100;
        // Catches a unit slip (10x), not normal recipe variation.
        expect($ratio)->toBeGreaterThan(0.5, $name)->toBeLessThan(1.6, $name)
            ->and($food->nutrient_ref)->toBe("recipe:{$name}");
    }
    foreach ($data['new'] as $name => $dish) {
        expect(Food::where('name', $name)->value('source'))->toBe('recipe');
    }
});

it('seeds dishes: existing ones keep their kcal, new ones are matchable by alias', function () {
    $this->seed();
    $this->seed(); // idempotent

    expect(Food::where('name', 'biryani')->value('kcal_per_serving'))->toBe(450.0)
        ->and((float) Food::where('name', 'palak paneer')->value('iron_mg'))->toBeGreaterThan(1.0)
        ->and(Food::where('name', 'aloo gobi')->count())->toBe(1)
        ->and(Food::where('name', 'pizza')->value('iron_mg'))->toBeNull(); // no recipe: unknown

    $gobi = Food::where('name', 'aloo gobi')->first();
    expect((float) $gobi->kcal_per_serving)->toBe(round((float) $gobi->kcal_per_100 * 1.5));

    $m = app(FoodMatcher::class)->match('bhindi', 1, 'bowl');
    expect($m['source'])->toBe('db')->and($m['kcal'])->toBeGreaterThan(0);
});

it('counts dishes in the day total and flags them in Foods with', function () {
    $this->seed();
    $user = User::factory()->create();
    $food = Food::where('name', 'palak paneer')->first();
    $meal = $user->mealEntries()->create(['meal_slot' => 'lunch', 'logged_at' => now(), 'kcal_total' => 270, 'kcal_incomplete' => false]);
    $meal->items()->create(['food_id' => $food->id, 'name' => 'palak paneer', 'qty' => 1, 'unit' => 'bowl', 'kcal' => 270]);

    $iron = collect(app(NutrientTotals::class)->forMeals($user->mealEntries()->with('items')->get()))->firstWhere('key', 'iron');
    expect($iron['foods_counted'])->toBe(1)
        ->and($iron['amount'])->toBe(round((float) $food->iron_mg * 1.5, 2)); // 270 kcal / 180 kcal per 100 g = 150 g

    $foods = $this->withToken($user->createToken('phone')->plainTextToken)
        ->getJson('/api/v1/biomarkers/folate/foods')->assertOk()->json('data.foods');
    $flags = array_column($foods, 'recipe', 'name');
    expect($flags)->toContain(true)->and($flags['spinach'])->toBeFalse();
});

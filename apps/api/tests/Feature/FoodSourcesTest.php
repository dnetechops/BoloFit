<?php

use App\Models\Food;
use App\Models\User;
use App\Services\VoiceLog\FoodMatcher;

beforeEach(function () {
    $this->seed();
    $this->withToken(User::factory()->create()->createToken('phone')->plainTextToken);
});

it('lists foods rich in vitamin D, per serving and per 100 g, from USDA', function () {
    $r = $this->getJson('/api/v1/biomarkers/vitamin_d/foods')->assertOk()
        ->assertJsonPath('data.marker', 'vitamin_d')
        ->assertJsonPath('data.nutrient', ['key' => 'vitamin_d', 'name' => 'Vitamin D', 'unit' => 'µg'])
        ->assertJsonPath('data.source', 'USDA FoodData Central')
        ->json('data.foods');

    expect($r[0])->toBe(['name' => 'salmon', 'per_serving' => 11.14, 'serving_unit' => 'piece', 'per_100g' => 13.1, 'recipe' => false]);
    $names = array_column($r, 'name');
    expect($names)->toContain('sardines', 'fortified milk', 'egg')
        ->and(count($r))->toBeLessThanOrEqual(8);
    // Richest per serving first; tiny amounts (curd) are left out.
    expect(array_column($r, 'per_serving'))->toBe(collect($r)->pluck('per_serving')->sortDesc()->values()->all())
        ->and($names)->not->toContain('curd');
});

it('maps iron tests to iron, and tests without a dietary nutrient to none', function () {
    $iron = $this->getJson('/api/v1/biomarkers/ferritin/foods')->assertOk()
        ->assertJsonPath('data.nutrient.key', 'iron')->json('data.foods');
    expect(array_column($iron, 'name'))->toContain('chicken liver', 'spinach');
    $this->getJson('/api/v1/biomarkers/hemoglobin/foods')->assertJsonPath('data.nutrient.unit', 'mg');

    $this->getJson('/api/v1/biomarkers/hba1c/foods')->assertOk()
        ->assertJsonPath('data.nutrient', null)
        ->assertJsonPath('data.foods', []);
});

it('404s an unknown test and needs a login', function () {
    $this->getJson('/api/v1/biomarkers/unicorn/foods')->assertNotFound();
    $this->app['auth']->forgetGuards();
    $this->withToken('nope')->getJson('/api/v1/biomarkers/vitamin_d/foods')->assertUnauthorized();
});

it('never guesses: dishes without a recipe stay unknown, generic milk is the unfortified kind', function () {
    expect(Food::where('name', 'pizza')->value('vitamin_d_mcg'))->toBeNull()
        ->and((float) Food::where('name', 'milk')->value('vitamin_d_mcg'))->toBe(0.1)
        ->and((float) Food::where('name', 'fortified milk')->value('vitamin_d_mcg'))->toBe(1.2)
        ->and(Food::where('name', 'mackerel')->value('vitamin_d_mcg'))->toBeNull() // not analysed by USDA
        ->and(Food::where('name', 'egg')->value('nutrient_ref'))->toBe('usda-sr:173424');
});

it('keeps FoodSeeder calories, is idempotent, and new foods are matchable by alias', function () {
    $this->seed();
    expect(Food::where('name', 'roti')->value('kcal_per_serving'))->toBe(120.0)
        ->and(Food::where('name', 'salmon')->count())->toBe(1)
        ->and(Food::where('name', 'spinach')->value('source'))->toBe('usda');

    $m = app(FoodMatcher::class)->match('palak', 1, 'cup');
    expect($m['source'])->toBe('db')->and($m['kcal'])->toBe(41.4); // 23 kcal/100 g x 180 g
});

it('gives every name and alias to exactly one food', function () {
    $all = Food::all()->flatMap(fn (Food $f) => [$f->name, ...($f->aliases ?? [])])->map(fn ($n) => mb_strtolower($n));
    expect($all->duplicates()->all())->toBe([]);
});

it('extracts the mapped foods and dish ingredients from USDA CSVs, keeping unknown values null', function () {
    $dir = sys_get_temp_dir().'/usda-'.uniqid();
    mkdir($dir);
    $map = require database_path('data/usda_foods.php');
    $recipes = require database_path('data/dish_recipes.php');
    $ids = [...array_values($map['existing']), ...array_column($map['new'], 'fdc'), ...array_filter($recipes['ingredients'])];

    $food = fopen("{$dir}/food.csv", 'w');
    fputcsv($food, ['fdc_id', 'data_type', 'description', 'food_category_id', 'publication_date'], escape: '');
    foreach ($ids as $id) {
        fputcsv($food, [$id, 'sr_legacy_food', "Food {$id}, raw", '1', '2019-04-01'], escape: '');
    }
    fputcsv($food, [999, 'sr_legacy_food', 'Not ours', '1', '2019-04-01'], escape: '');
    fclose($food);
    $nut = fopen("{$dir}/food_nutrient.csv", 'w');
    fputcsv($nut, ['id', 'fdc_id', 'nutrient_id', 'amount'], escape: '');
    fputcsv($nut, [1, 173424, 1114, '2.2'], escape: '');
    fputcsv($nut, [2, 173424, 1008, '155'], escape: '');
    fputcsv($nut, [3, 999, 1114, '50'], escape: '');
    fclose($nut);

    $this->artisan('foods:usda-extract', ['dir' => $dir, '--out' => "{$dir}/out.json"])->assertSuccessful();
    $out = json_decode(file_get_contents("{$dir}/out.json"), true)['foods'];
    expect($out)->toHaveCount(count(array_unique($ids)))->not->toHaveKey(999)->toHaveKey(171411) // oil, a recipe ingredient
        ->and($out[173424])->toMatchArray(['description' => 'Food 173424, raw', 'kcal' => 155, 'vitamin_d_mcg' => 2.2, 'iron_mg' => null]);

    unlink("{$dir}/food.csv");
    $this->artisan('foods:usda-extract', ['dir' => $dir])->assertFailed();
});

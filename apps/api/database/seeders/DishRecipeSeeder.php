<?php

namespace Database\Seeders;

use App\Models\Food;
use App\Services\Nutrition\DishRecipes;
use App\Services\Nutrition\NutrientCatalog;
use Illuminate\Database\Seeder;

/**
 * Mixed dishes from typical home recipes (database/data/dish_recipes.php).
 * Existing dishes get nutrients only (their kcal and servings stay as FoodSeeder set them);
 * new dishes come entirely from the recipe (source = recipe). Idempotent; run after UsdaFoodSeeder.
 */
class DishRecipeSeeder extends Seeder
{
    public function run(): void
    {
        $data = require database_path('data/dish_recipes.php');
        $dishes = DishRecipes::fromData();
        $columns = NutrientCatalog::columns();

        $micros = fn (string $name, array $per100) => array_intersect_key($per100, array_flip($columns))
            + ['nutrient_ref' => "recipe:{$name}"];

        foreach ($data['existing'] as $name => $recipe) {
            $kcal = Food::where('name', $name)->value('kcal_per_100');
            Food::where('name', $name)->update($micros($name, NutrientCatalog::scaleMacros($dishes->per100($recipe), $kcal)));
        }

        $now = now();
        $rows = [];
        foreach ($data['new'] as $name => $dish) {
            $per100 = $dishes->per100($dish);
            [$unit, $grams] = $dish['serving'];
            $kcal = round($per100['kcal'], 1);
            $rows[] = [
                'name' => $name,
                'aliases' => json_encode($dish['aliases']),
                'kcal_per_100' => $kcal,
                'kcal_per_serving' => round($kcal * $grams / 100),
                'serving_unit' => $unit,
                'source' => 'recipe',
                'created_at' => $now,
                'updated_at' => $now,
            ] + $micros($name, $per100);
        }

        Food::upsert($rows, uniqueBy: ['name'], update: [
            'aliases', 'kcal_per_100', 'kcal_per_serving', 'serving_unit', 'source', 'updated_at', ...$columns, 'nutrient_ref',
        ]);
    }
}

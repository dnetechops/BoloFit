<?php

namespace Database\Seeders;

use App\Models\Food;
use App\Services\Nutrition\NutrientCatalog;
use Illuminate\Database\Seeder;

/**
 * Macro- and micronutrients from USDA FoodData Central (database/data/usda_foods.php + usda_nutrients.json).
 * Existing foods get nutrients only (their kcal and servings stay as FoodSeeder set them);
 * new foods come entirely from USDA. Idempotent; run after FoodSeeder.
 */
class UsdaFoodSeeder extends Seeder
{
    public function run(): void
    {
        $map = require database_path('data/usda_foods.php');
        $usda = json_decode(file_get_contents(database_path('data/usda_nutrients.json')), true, flags: JSON_THROW_ON_ERROR)['foods'];
        $columns = NutrientCatalog::columns();

        $micros = fn (int $fdc) => array_intersect_key($usda[$fdc], array_flip($columns)) + ['nutrient_ref' => "usda-sr:{$fdc}"];

        foreach ($map['existing'] as $name => $fdc) {
            $kcal = Food::where('name', $name)->value('kcal_per_100');
            Food::where('name', $name)->update(
                array_intersect_key(NutrientCatalog::scaleMacros($usda[$fdc], $kcal), array_flip($columns))
                + ['nutrient_ref' => "usda-sr:{$fdc}"],
            );
        }

        $now = now();
        Food::upsert(
            array_map(function (array $f) use ($usda, $micros, $now) {
                [$unit, $grams] = $f['serving'];
                $kcal = $usda[$f['fdc']]['kcal'];

                return [
                    'name' => $f['name'],
                    'aliases' => json_encode($f['aliases']),
                    'kcal_per_100' => $kcal,
                    'kcal_per_serving' => $kcal === null ? null : round($kcal * $grams / 100, 1),
                    'serving_unit' => $unit,
                    'source' => 'usda',
                    'created_at' => $now,
                    'updated_at' => $now,
                ] + $micros($f['fdc']);
            }, $map['new']),
            uniqueBy: ['name'],
            update: ['aliases', 'kcal_per_100', 'kcal_per_serving', 'serving_unit', 'source', 'updated_at', ...$columns, 'nutrient_ref'],
        );
    }
}

<?php

namespace App\Console\Commands;

use App\Services\Nutrition\NutrientCatalog;
use Illuminate\Console\Command;

/**
 * Reads USDA FoodData Central SR Legacy (public domain) CSVs and writes the values for the foods in
 * database/data/usda_foods.php and the dish ingredients in database/data/dish_recipes.php to
 * database/data/usda_nutrients.json, which UsdaFoodSeeder and DishRecipeSeeder load.
 * The CSVs (~40 MB) are not committed; the small JSON is.
 *
 *   curl -O https://fdc.nal.usda.gov/fdc-datasets/FoodData_Central_sr_legacy_food_csv_2018-04.zip
 *   unzip FoodData_Central_sr_legacy_food_csv_2018-04.zip -d /tmp/usda
 *   php artisan foods:usda-extract /tmp/usda/FoodData_Central_sr_legacy_food_csv_2018-04
 */
class ExtractUsdaNutrients extends Command
{
    protected $signature = 'foods:usda-extract {dir : Unzipped SR Legacy CSV folder} {--out= : Output JSON path}';

    protected $description = 'Extract macro- and micronutrients for our mapped foods and dish ingredients from USDA SR Legacy CSVs';

    public function handle(): int
    {
        $dir = rtrim($this->argument('dir'), '/');
        foreach (['food.csv', 'food_nutrient.csv'] as $f) {
            if (! is_file("{$dir}/{$f}")) {
                $this->error("Not found: {$dir}/{$f}");

                return self::FAILURE;
            }
        }

        $map = require database_path('data/usda_foods.php');
        $recipes = require database_path('data/dish_recipes.php');
        $ids = array_fill_keys([
            ...array_values($map['existing']),
            ...array_column($map['new'], 'fdc'),
            ...array_filter(array_values($recipes['ingredients'])),
        ], true);

        $wanted = [NutrientCatalog::USDA_KCAL => 'kcal'];
        foreach ([...NutrientCatalog::MACROS, ...NutrientCatalog::NUTRIENTS] as $n) {
            $wanted[$n['usda_id']] = $n['column'];
        }

        $out = [];
        foreach ($this->rows("{$dir}/food.csv") as $r) {
            if (isset($ids[(int) $r['fdc_id']])) {
                // Absent from food_nutrient.csv = not analysed: stays null, never 0.
                $out[(int) $r['fdc_id']] = ['description' => $r['description']] + array_fill_keys($wanted, null);
            }
        }
        foreach ($this->rows("{$dir}/food_nutrient.csv") as $r) {
            $id = (int) $r['fdc_id'];
            $col = $wanted[(int) $r['nutrient_id']] ?? null;
            if ($col !== null && isset($out[$id]) && $r['amount'] !== '') {
                $out[$id][$col] = round((float) $r['amount'], 2);
            }
        }

        $missing = array_diff(array_keys($ids), array_keys($out));
        if ($missing !== []) {
            $this->error('Not in this dataset: '.implode(', ', $missing));

            return self::FAILURE;
        }

        ksort($out);
        $path = $this->option('out') ?? database_path('data/usda_nutrients.json');
        file_put_contents($path, json_encode([
            'source' => 'USDA, Agricultural Research Service. FoodData Central: SR Legacy, April 2018. Public domain.',
            'per' => '100 g edible portion',
            'foods' => $out,
        ], JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES)."\n");
        $this->info('Wrote '.count($out)." foods to {$path}");

        return self::SUCCESS;
    }

    /** @return \Generator<array<string, string>> */
    private function rows(string $file): \Generator
    {
        $h = fopen($file, 'r');
        $head = fgetcsv($h, escape: '');
        while (($row = fgetcsv($h, escape: '')) !== false) {
            if (count($row) === count($head)) {
                yield array_combine($head, $row);
            }
        }
        fclose($h);
    }
}

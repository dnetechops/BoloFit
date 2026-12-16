<?php

namespace App\Services\Nutrition;

/**
 * Nutrients per 100 g of a cooked dish, added up from its typical home recipe
 * (database/data/dish_recipes.php) and USDA values per ingredient (database/data/usda_nutrients.json).
 *
 * A nutrient that any ingredient lacks stays null for the dish: never guessed, never counted as zero.
 */
final class DishRecipes
{
    /**
     * @param  array<string, int|null>  $ingredients  name => USDA fdc id (null = water, no nutrients)
     * @param  array<int|string, array<string, mixed>>  $usda  fdc id => per-100 g values
     */
    public function __construct(private array $ingredients, private array $usda) {}

    public static function fromData(): self
    {
        $recipes = require database_path('data/dish_recipes.php');
        $usda = json_decode(file_get_contents(database_path('data/usda_nutrients.json')), true, flags: JSON_THROW_ON_ERROR)['foods'];

        return new self($recipes['ingredients'], $usda);
    }

    /**
     * @param  array{ingredients: array<string, int|float>, yield?: int|float}  $recipe
     * @return array<string, float|null> kcal plus one entry per NutrientCatalog column, per 100 g cooked
     */
    public function per100(array $recipe): array
    {
        $fields = ['kcal', ...array_column(NutrientCatalog::NUTRIENTS, 'column')];
        $totals = array_fill_keys($fields, 0.0);
        $weight = 0.0;

        foreach ($recipe['ingredients'] as $name => $grams) {
            if (! array_key_exists($name, $this->ingredients)) {
                throw new \InvalidArgumentException("Unknown ingredient: {$name}");
            }
            $weight += $grams;
            $fdc = $this->ingredients[$name];
            if ($fdc === null) {
                continue; // water
            }
            $values = $this->usda[$fdc] ?? throw new \InvalidArgumentException("No USDA values for {$name} ({$fdc})");
            foreach ($fields as $f) {
                $v = $values[$f] ?? null;
                $totals[$f] = ($totals[$f] === null || $v === null) ? null : $totals[$f] + $v * $grams / 100;
            }
        }

        $yield = (float) ($recipe['yield'] ?? $weight);
        if ($yield <= 0) {
            throw new \InvalidArgumentException('A recipe needs a positive yield');
        }

        return array_map(
            fn (?float $t) => $t === null ? null : round($t * 100 / $yield, 2),
            $totals,
        );
    }
}

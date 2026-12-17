<?php

namespace App\Services\Nutrition;

use App\Models\Food;
use Illuminate\Support\Collection;

/**
 * Micronutrients in what the user logged, summed from the foods table (USDA values).
 *
 * An item's amount = the food's value per 100 g x the grams eaten, and grams come from the item's
 * own kcal (FoodMatcher computed it from the same food): grams = kcal / kcal_per_100 x 100.
 * An item counts only when its food, its kcal and that nutrient are all known. We never guess the
 * rest, so every total says how many of the day's foods it covers. Amounts only, never a target.
 */
class NutrientTotals
{
    /** Protein, carbs and fat in the same shape as forMeals(). */
    public function macrosForMeals(Collection $meals): array
    {
        return $this->forMeals($meals, NutrientCatalog::MACROS);
    }

    /**
     * @param  Collection  $meals  MealEntry models with `items` loaded
     * @param  array<string, array{name: string, unit: string, column: string}>  $catalog
     * @return list<array{key: string, name: string, unit: string, amount: float, foods_counted: int, foods_total: int}>
     */
    public function forMeals(Collection $meals, array $catalog = NutrientCatalog::NUTRIENTS): array
    {
        $items = $meals->flatMap(fn ($m) => $m->items);
        $foods = Food::whereIn('id', $items->pluck('food_id')->filter()->unique()->values())->get()->keyBy('id');

        $totals = [];
        foreach ($catalog as $key => $n) {
            $amount = 0.0;
            $counted = 0;
            foreach ($items as $item) {
                $value = $this->amount($item, $foods->get($item->food_id), $n['column']);
                if ($value !== null) {
                    $amount += $value;
                    $counted++;
                }
            }
            $totals[] = [
                'key' => $key,
                'name' => $n['name'],
                'unit' => $n['unit'],
                'amount' => round($amount, 2),
                'foods_counted' => $counted,
                'foods_total' => $items->count(),
            ];
        }

        return $totals;
    }

    private function amount($item, ?Food $food, string $column): ?float
    {
        $per100 = $food?->{$column};
        if ($food === null || $per100 === null || $item->kcal === null || ! $food->kcal_per_100) {
            return null;
        }

        return (float) $per100 * (float) $item->kcal / (float) $food->kcal_per_100;
    }
}

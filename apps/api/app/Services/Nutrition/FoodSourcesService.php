<?php

namespace App\Services\Nutrition;

use App\Models\Food;

/**
 * Foods in our database that contain the nutrient a lab test relates to, richest per serving first.
 * General nutrition information: the same list for every user, whatever their result.
 * Dishes (recipe = true) are worked out from a typical home recipe (DishRecipes), so the app says so.
 */
class FoodSourcesService
{
    /** Foods giving less than this share (5%) of the top food's amount per serving are left out. */
    private const MIN_SHARE = 0.05;

    /**
     * @return array{marker: string, nutrient: array{key: string, name: string, unit: string}|null,
     *     foods: list<array{name: string, per_serving: float|null, serving_unit: string|null, per_100g: float, recipe: bool}>}
     */
    public function forMarker(string $marker, int $limit = 8): array
    {
        $n = NutrientCatalog::forMarker($marker);
        if ($n === null) {
            return ['marker' => $marker, 'nutrient' => null, 'foods' => []];
        }

        $foods = Food::query()
            ->where($n['column'], '>', 0)
            ->get(['name', 'kcal_per_100', 'kcal_per_serving', 'serving_unit', 'nutrient_ref', $n['column']])
            ->map(function (Food $f) use ($n) {
                $per100 = (float) $f->{$n['column']};
                // A serving's weight follows from its kcal; unknown when either kcal is missing.
                $perServing = $f->kcal_per_100 > 0 && $f->kcal_per_serving !== null
                    ? round($per100 * $f->kcal_per_serving / $f->kcal_per_100, 2)
                    : null;

                return [
                    'name' => $f->name,
                    'per_serving' => $perServing,
                    'serving_unit' => $perServing === null ? null : $f->serving_unit,
                    'per_100g' => $per100,
                    'recipe' => str_starts_with((string) $f->nutrient_ref, 'recipe:'),
                ];
            })
            ->sortByDesc(fn (array $f) => [$f['per_serving'] ?? -1, $f['per_100g']])
            ->values();

        $top = $foods->first()['per_serving'] ?? null;
        if ($top !== null) {
            $foods = $foods->filter(fn (array $f) => ($f['per_serving'] ?? 0) >= $top * self::MIN_SHARE);
        }

        return [
            'marker' => $marker,
            'nutrient' => ['key' => $n['key'], 'name' => $n['name'], 'unit' => $n['unit']],
            'foods' => $foods->take($limit)->values()->all(),
        ];
    }
}

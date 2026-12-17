<?php

namespace App\Services\Nutrition;

/**
 * The micronutrients we store per food, and which lab test each one relates to.
 *
 * The link is factual ("ferritin measures stored iron; these foods contain iron"), never a
 * recommendation: we list foods the same way whatever the user's result is, and never say what
 * anyone should eat. Tests with no single dietary nutrient (HbA1c, cholesterol, TSH...) map to none.
 */
final class NutrientCatalog
{
    /** @var array<string, array{name: string, unit: string, column: string, usda_id: int}> */
    public const NUTRIENTS = [
        'vitamin_d' => ['name' => 'Vitamin D', 'unit' => 'µg', 'column' => 'vitamin_d_mcg', 'usda_id' => 1114],
        'vitamin_b12' => ['name' => 'Vitamin B12', 'unit' => 'µg', 'column' => 'vitamin_b12_mcg', 'usda_id' => 1178],
        'folate' => ['name' => 'Folate', 'unit' => 'µg DFE', 'column' => 'folate_mcg', 'usda_id' => 1190],
        'iron' => ['name' => 'Iron', 'unit' => 'mg', 'column' => 'iron_mg', 'usda_id' => 1089],
        'calcium' => ['name' => 'Calcium', 'unit' => 'mg', 'column' => 'calcium_mg', 'usda_id' => 1087],
    ];

    /**
     * Macronutrients per 100 g (columns from the core foods table). Amounts only: no targets or
     * "high/low" labels. Carbs are USDA "carbohydrate, by difference" (fibre included).
     *
     * @var array<string, array{name: string, unit: string, column: string, usda_id: int}>
     */
    public const MACROS = [
        'protein' => ['name' => 'Protein', 'unit' => 'g', 'column' => 'protein_g', 'usda_id' => 1003],
        'carbs' => ['name' => 'Carbs', 'unit' => 'g', 'column' => 'carbs_g', 'usda_id' => 1005],
        'fat' => ['name' => 'Fat', 'unit' => 'g', 'column' => 'fat_g', 'usda_id' => 1004],
    ];

    /**
     * Macros scaled to the food's own kcal per 100 g, so protein, carbs and fat add up to the calories
     * we show (a food's seeded kcal can differ from its USDA or recipe source, e.g. a proxy ingredient).
     *
     * @param  array<string, float|int|null>  $values  per-100 g values incl. `kcal` from the source
     * @return array<string, float|int|null>
     */
    public static function scaleMacros(array $values, float|int|string|null $kcalPer100): array
    {
        $source = $values['kcal'] ?? null;
        if ($kcalPer100 === null || ! $source) {
            return $values;
        }
        foreach (self::MACROS as $m) {
            if (isset($values[$m['column']])) {
                $values[$m['column']] = round($values[$m['column']] * (float) $kcalPer100 / $source, 2);
            }
        }

        return $values;
    }

    /** Every per-100 g column filled from USDA (macros, then micronutrients). @return list<string> */
    public static function columns(): array
    {
        return [...array_column(self::MACROS, 'column'), ...array_column(self::NUTRIENTS, 'column')];
    }

    /** BiomarkerCatalog key => nutrient key. */
    public const FOR_MARKER = [
        'vitamin_d' => 'vitamin_d',
        'vitamin_b12' => 'vitamin_b12',
        'folate' => 'folate',
        'iron' => 'iron',
        'ferritin' => 'iron',
        'hemoglobin' => 'iron',
        'calcium' => 'calcium',
    ];

    /** USDA nutrient id for energy (kcal). */
    public const USDA_KCAL = 1008;

    /** @return array{key: string, name: string, unit: string, column: string, usda_id: int}|null */
    public static function forMarker(string $marker): ?array
    {
        $key = self::FOR_MARKER[$marker] ?? null;

        return $key === null ? null : ['key' => $key] + self::NUTRIENTS[$key];
    }
}

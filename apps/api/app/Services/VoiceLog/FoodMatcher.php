<?php

namespace App\Services\VoiceLog;

use App\Models\Food;

/**
 * Maps an extracted food name + quantity to the foods table.
 * v1: exact name/alias match. v2 (M18): then FoodSearch, which matches spelling variants
 * ("daal", "panir") and otherwise may return a `suggestion` for the app to offer, never to save.
 */
class FoodMatcher
{
    public function __construct(private FoodSearch $search) {}

    /** @return array{food_id: int|null, kcal: float|null, source: string, suggestion: array{name: string, kcal: float|null}|null} */
    public function match(string $name, ?float $qty, ?string $unit): array
    {
        $name = mb_strtolower(trim($name));

        $food = Food::query()
            ->where('name', $name)
            ->orWhereJsonContains('aliases', $name)
            ->first();

        if (! $food) {
            $found = $this->search->resolve($name);
            $food = $found['food'];
            if (! $food) {
                $s = $found['suggestion'];

                return ['food_id' => null, 'kcal' => null, 'source' => 'unmatched',
                    'suggestion' => $s ? ['name' => $s->name, 'kcal' => $this->kcal($s, $qty, $unit)] : null];
            }
        }

        $kcal = $this->kcal($food, $qty, $unit);

        return $kcal === null
            ? ['food_id' => $food->id, 'kcal' => null, 'source' => 'unmatched', 'suggestion' => null]
            : ['food_id' => $food->id, 'kcal' => $kcal, 'source' => 'db', 'suggestion' => null];
    }

    private function kcal(Food $food, ?float $qty, ?string $unit): ?float
    {
        $qty ??= 1;
        $byWeight = in_array($unit, ['g', 'ml'], true);
        $base = $byWeight ? $food->kcal_per_100 : $food->kcal_per_serving;

        if ($base === null) {
            return null;
        }

        $kcal = $byWeight
            ? $base * $qty / 100
            : $base * $qty * $this->unitFactor($unit, $food->serving_unit);

        return round($kcal, 1);
    }

    /** Rough conversions between household units; refine with per-food serving data. */
    private function unitFactor(?string $unit, ?string $servingUnit): float
    {
        if ($unit === null || $unit === $servingUnit) {
            return 1.0;
        }

        return match ([$unit, $servingUnit]) {
            ['plate', 'bowl'] => 1.5,
            ['bowl', 'plate'] => 0.67,
            default => 1.0,
        };
    }
}

<?php

namespace App\Services\VoiceLog;

use App\Models\Food;

/**
 * Maps an extracted food name + quantity to the foods table.
 * v1: exact name/alias match. v2: add trigram / embedding search.
 */
class FoodMatcher
{
    public function match(string $name, ?float $qty, ?string $unit): array
    {
        $name = mb_strtolower(trim($name));

        $food = Food::query()
            ->where('name', $name)
            ->orWhereJsonContains('aliases', $name)
            ->first();

        if (! $food) {
            return ['food_id' => null, 'kcal' => null, 'source' => 'unmatched'];
        }

        $qty ??= 1;
        $byWeight = in_array($unit, ['g', 'ml'], true);
        $base = $byWeight ? $food->kcal_per_100 : $food->kcal_per_serving;

        if ($base === null) {
            return ['food_id' => $food->id, 'kcal' => null, 'source' => 'unmatched'];
        }

        $kcal = $byWeight
            ? $base * $qty / 100
            : $base * $qty * $this->unitFactor($unit, $food->serving_unit);

        return ['food_id' => $food->id, 'kcal' => round($kcal, 1), 'source' => 'db'];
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

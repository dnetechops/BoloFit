<?php

namespace App\Services\VoiceLog;

use App\Models\Food;
use App\Services\Nutrition\Portions;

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

    /**
     * M27: household portions (katori, bowl, plate, cup, tbsp, g, kg ...) via Portions. Replaces the old
     * plate/bowl factor, which counted any other unit as one serving: a guess. Now unknown = null.
     */
    private function kcal(Food $food, ?float $qty, ?string $unit): ?float
    {
        return Portions::kcal($food, $qty, $unit);
    }
}

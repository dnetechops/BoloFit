<?php

namespace App\Services\Nutrition;

use App\Services\VoiceLog\FoodMatcher;
use App\Services\VoiceLog\FoodSearch;
use Illuminate\Support\Facades\Auth;

/**
 * FoodMatcher plus the signed-in user's own calories (M26), bound in its place by AppServiceProvider,
 * so the parser, confirm, edits and usual meals all use it without changing FoodMatcher.
 *
 * Order: the shared foods table first; only when it has no calories does the user's own value count
 * (source "own"). With no signed-in user (console, admin) it is plain FoodMatcher.
 */
class PersonalFoodMatcher extends FoodMatcher
{
    public function __construct(FoodSearch $search, private OwnFoods $own)
    {
        parent::__construct($search);
    }

    public function match(string $name, ?float $qty, ?string $unit): array
    {
        $shared = parent::match($name, $qty, $unit);
        $userId = Auth::id();
        if ($shared['source'] === 'db' || $userId === null) {
            return $shared;
        }

        $food = $this->own->find((int) $userId, $name, $unit);

        return $food === null ? $shared
            : ['food_id' => null, 'kcal' => OwnFoods::kcal($food, $qty), 'source' => 'own', 'suggestion' => null];
    }
}

<?php

namespace App\Http\Resources\Api\V1;

use App\Models\MealEntry;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** One saved meal (schema LoggedMeal). Times are in the user's timezone. */
class MealEntryResource extends JsonResource
{
    /** @return array<string, mixed> */
    public function toArray(Request $request): array
    {
        return self::shape($this->resource, $request->user()?->timezone ?: 'UTC');
    }

    /** @return array<string, mixed> */
    public static function shape(MealEntry $m, string $tz): array
    {
        $num = fn ($v) => $v === null ? null : (float) $v;

        return [
            'id' => $m->id,
            'meal_slot' => $m->meal_slot,
            'logged_at' => $m->logged_at?->copy()->setTimezone($tz)->toIso8601String(),
            'kcal_total' => $num($m->kcal_total),
            'kcal_incomplete' => (bool) $m->kcal_incomplete,
            'items' => $m->items->map(fn ($i) => [
                'id' => $i->id,
                'name' => $i->name,
                'qty' => $num($i->qty),
                'unit' => $i->unit,
                'kcal' => $num($i->kcal),
                // db: shared foods; own: the user's own number (M26); unmatched: unknown.
                'kcal_source' => $i->kcal === null ? 'unmatched' : ($i->food_id === null ? 'own' : 'db'),
            ])->values(),
        ];
    }
}

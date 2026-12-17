<?php

namespace App\Http\Resources\Api\V1;

use App\Models\OwnFood;
use App\Services\Nutrition\OwnFoods;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** Schema OwnFood (M26). unit null = one serving; per_100 when the number is for 100 g / ml. */
class OwnFoodResource extends JsonResource
{
    /** @return array<string, mixed> */
    public function toArray(Request $request): array
    {
        return self::shape($this->resource);
    }

    /** @return array<string, mixed> */
    public static function shape(OwnFood $f): array
    {
        return [
            'id' => $f->id,
            'name' => $f->name,
            'unit' => $f->unit === '' ? null : $f->unit,
            'kcal' => (float) $f->kcal,
            'per_100' => in_array($f->unit, OwnFoods::PER_100, true),
        ];
    }
}

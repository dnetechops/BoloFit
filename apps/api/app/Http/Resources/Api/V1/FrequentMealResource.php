<?php

namespace App\Http\Resources\Api\V1;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** One usual meal (schema FrequentMeal in openapi.yaml). */
class FrequentMealResource extends JsonResource
{
    /** @return array<string, mixed> */
    public function toArray(Request $request): array
    {
        return [
            'key' => $this->resource['key'],
            'meal_slot' => $this->resource['meal_slot'],
            'label' => $this->resource['label'],
            'times' => $this->resource['times'],
            'last_logged_at' => $this->resource['last_logged_at'],
            'items' => $this->resource['items'],
        ];
    }
}

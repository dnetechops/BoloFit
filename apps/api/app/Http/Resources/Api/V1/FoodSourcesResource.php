<?php

namespace App\Http\Resources\Api\V1;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** GET /biomarkers/{marker}/foods. Built from FoodSourcesService::forMarker(). */
class FoodSourcesResource extends JsonResource
{
    /** @return array<string, mixed> */
    public function toArray(Request $request): array
    {
        return $this->resource + ['source' => 'USDA FoodData Central'];
    }
}

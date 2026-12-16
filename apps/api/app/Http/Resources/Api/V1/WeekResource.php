<?php

namespace App\Http\Resources\Api\V1;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** GET /weeks/{date} (schema Week). Wraps WeekService::week(). */
class WeekResource extends JsonResource
{
    /** @return array<string, mixed> */
    public function toArray(Request $request): array
    {
        $w = $this->resource;

        return [
            'start' => $w['start'],
            'end' => $w['end'],
            'timezone' => $w['timezone'],
            'is_current' => $w['is_current'],
            'water_goal_ml' => $w['water_goal_ml'],
            'step_goal' => $w['step_goal'],
            'days' => $w['days']->values(),
            'averages' => $w['averages'],
            'nutrient_averages' => $w['nutrient_averages'],
        ];
    }
}

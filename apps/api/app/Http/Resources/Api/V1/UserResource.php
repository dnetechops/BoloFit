<?php

namespace App\Http\Resources\Api\V1;

use App\Models\User;
use App\Services\Profile\CalorieTarget;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin User */
class UserResource extends JsonResource
{
    /** @return array<string, mixed> */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'name' => $this->name,
            'email' => $this->email,
            'timezone' => $this->timezone,
            'height_cm' => $this->height_cm,
            'weight_kg' => $this->weight_kg,
            'date_of_birth' => $this->date_of_birth?->format('Y-m-d'),
            'sex' => $this->sex?->value,
            'daily_water_goal_ml' => $this->daily_water_goal_ml,
            'daily_step_goal' => $this->daily_step_goal,
            'daily_kcal_goal' => $this->daily_kcal_goal,
            'activity_level' => $this->activity_level,
            'kcal_target' => CalorieTarget::for($this->resource),
            'created_at' => $this->created_at?->toIso8601String(),
        ];
    }
}

<?php

namespace App\Http\Resources\Api\V1;

use App\Models\User;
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
            'created_at' => $this->created_at?->toIso8601String(),
        ];
    }
}

<?php

namespace App\Http\Resources\Api\V1;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** One local day of entries (schema Day in openapi.yaml). Wraps DayService::forDate() output. */
class DayResource extends JsonResource
{
    /** @return array<string, mixed> */
    public function toArray(Request $request): array
    {
        $d = $this->resource;
        $tz = $d['timezone'];

        return [
            'date' => $d['date'],
            'timezone' => $d['timezone'],
            'totals' => [
                'kcal_in' => round($d['kcal_in']),
                'kcal_incomplete' => $d['kcal_incomplete'],
                'water_ml' => $d['water_ml'],
                'water_goal_ml' => $d['water_goal_ml'],
                'exercise_min' => $d['exercise_min'],
                'sleep_hours' => $d['sleep_hours'],
            ],
            'nutrients' => $d['nutrients'],
            'macros' => $d['macros'],
            'meals' => $d['meals']->map(fn ($m) => MealEntryResource::shape($m, $tz))->values(),
            'exercises' => $d['exercises']->map(fn ($e) => ExerciseEntryResource::shape($e, $tz, $d['exercise_matches'][$e->id] ?? null))->values(),
            'water' => $d['water']->map(fn ($w) => WaterEntryResource::shape($w, $tz))->values(),
            'sleep' => $d['sleep']->map(fn ($s) => SleepEntryResource::shape($s, $tz))->values(),
        ];
    }
}

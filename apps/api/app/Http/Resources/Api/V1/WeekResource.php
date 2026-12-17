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
            'kcal_goal' => $w['kcal_goal'],
            'summary' => $this->summary($w),
            'days' => $w['days']->values(),
            'averages' => $w['averages'],
            'nutrient_averages' => $w['nutrient_averages'],
            'macro_averages' => $w['macro_averages'],
        ];
    }

    /** Plain counts for the week so far: no scores, no judgement. */
    private function summary(array $w): array
    {
        $past = $w['days']->reject(fn ($d) => $d['future']);

        return [
            'days_so_far' => $past->count(),
            'days_with_meals' => $past->filter(fn ($d) => $d['meals'] > 0)->count(),
            'days_with_exercise' => $past->filter(fn ($d) => $d['exercise_min'] > 0)->count(),
            'exercise_min_total' => round((float) $past->sum('exercise_min'), 1),
            'steps_total' => $past->every(fn ($d) => $d['steps'] === null) ? null : (int) $past->sum('steps'),
        ];
    }
}

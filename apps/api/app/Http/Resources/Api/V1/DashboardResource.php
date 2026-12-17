<?php

namespace App\Http\Resources\Api\V1;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Support\Carbon;

/** GET /dashboard/today (schema Dashboard). Wraps DashboardService::today(). */
class DashboardResource extends JsonResource
{
    /** @return array<string, mixed> */
    public function toArray(Request $request): array
    {
        $d = $this->resource;
        $tz = $d['day']['timezone'];
        $day = (new DayResource($d['day']))->toArray($request);
        $at = fn ($t) => $t === null ? null : Carbon::parse($t, 'UTC')->setTimezone($tz)->toIso8601String();
        $mealsById = collect($day['meals'])->keyBy('id');
        $sleep = $d['sleep'];
        $next = $d['next_reminder'];

        return [
            'date' => $day['date'],
            'timezone' => $tz,
            'steps' => $d['steps'] === null ? null : (int) $d['steps'],
            'step_goal' => $d['step_goal'],
            'kcal_goal' => $d['kcal_goal'],
            'active_kcal' => $d['active_kcal'] === null ? null : round((float) $d['active_kcal']),
            'distance_km' => $d['distance_km'],
            'floors' => $d['floors'],
            'resting_hr' => $d['resting_hr'],
            'avg_hr' => $d['avg_hr'],
            'hrv_ms' => $d['hrv_ms'],
            'hrv_method' => $d['hrv_method'],
            'kcal_in' => $day['totals']['kcal_in'],
            'kcal_incomplete' => $day['totals']['kcal_incomplete'],
            'water_ml' => $day['totals']['water_ml'],
            'water_goal_ml' => $day['totals']['water_goal_ml'],
            'nutrients' => $day['nutrients'],
            'macros' => $day['macros'],
            'sleep' => $sleep === null ? null : [
                'id' => $sleep['id'],
                'hours' => $sleep['hours'],
                'started_at' => $at($sleep['started_at']),
                'ended_at' => $at($sleep['ended_at']),
                'source' => $sleep['source'],
            ],
            'meals_by_slot' => $d['meals_by_slot']->map(fn ($g) => [
                'slot' => $g['slot'],
                'kcal_total' => round($g['meals']->sum(fn ($m) => (float) $m->kcal_total)),
                'kcal_incomplete' => $g['meals']->contains(fn ($m) => $m->kcal_incomplete),
                'meals' => $g['meals']->map(fn ($m) => $mealsById[$m->id])->values(),
            ])->values(),
            'exercises' => $day['exercises'],
            'water' => $day['water'],
            'next_reminder' => $next === null ? null : [
                'schedule_id' => $next['schedule']->id,
                'type' => $next['schedule']->type,
                'label' => $next['schedule']->label,
                'at' => $next['at']->toIso8601String(),
            ],
            'health_synced_at' => $at($d['synced_at']),
        ];
    }
}

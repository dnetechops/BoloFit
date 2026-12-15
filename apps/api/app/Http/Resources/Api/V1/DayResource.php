<?php

namespace App\Http\Resources\Api\V1;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Support\Carbon;

/** One local day of entries (schema Day in openapi.yaml). Wraps DayService::forDate() output. */
class DayResource extends JsonResource
{
    /** @return array<string, mixed> */
    public function toArray(Request $request): array
    {
        $d = $this->resource;
        $at = fn (?Carbon $t) => $t?->copy()->setTimezone($d['timezone'])->toIso8601String();
        $num = fn ($v) => $v === null ? null : (float) $v;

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
            'meals' => $d['meals']->map(fn ($m) => [
                'id' => $m->id,
                'meal_slot' => $m->meal_slot,
                'logged_at' => $at($m->logged_at),
                'kcal_total' => $num($m->kcal_total),
                'kcal_incomplete' => $m->kcal_incomplete,
                'items' => $m->items->map(fn ($i) => [
                    'id' => $i->id,
                    'name' => $i->name,
                    'qty' => $num($i->qty),
                    'unit' => $i->unit,
                    'kcal' => $num($i->kcal),
                ])->values(),
            ])->values(),
            'exercises' => $d['exercises']->map(fn ($e) => [
                'id' => $e->id,
                'name' => $e->name,
                'logged_at' => $at($e->logged_at),
                'duration_min' => $num($e->duration_min),
                'distance_km' => $num($e->distance_km),
                'sets' => $e->sets === null ? null : (int) $e->sets,
                'reps' => $e->reps === null ? null : (int) $e->reps,
                'weight_kg' => $num($e->weight_kg),
                'source' => $e->source,
            ])->values(),
            'water' => $d['water']->map(fn ($w) => [
                'id' => $w->id,
                'ml' => (int) $w->ml,
                'logged_at' => $at($w->logged_at),
            ])->values(),
            'sleep' => $d['sleep']->map(fn ($s) => [
                'id' => $s->id,
                'hours' => (float) $s->hours,
                'logged_at' => $at($s->logged_at),
            ])->values(),
        ];
    }
}

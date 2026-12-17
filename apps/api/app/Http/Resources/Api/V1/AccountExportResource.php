<?php

namespace App\Http\Resources\Api\V1;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Support\Carbon;

/** GET /me/export (schema AccountExport). Wraps AccountService::export(). Times are in the user's timezone. */
class AccountExportResource extends JsonResource
{
    /** @return array<string, mixed> */
    public function toArray(Request $request): array
    {
        $d = $this->resource;
        $tz = $d['user']->timezone ?: 'UTC';
        $at = fn (?Carbon $t) => $t?->copy()->setTimezone($tz)->toIso8601String();

        return [
            'format_version' => 1,
            'exported_at' => now()->setTimezone($tz)->toIso8601String(),
            'profile' => (new UserResource($d['user']))->toArray($request),
            'meals' => $d['meals']->map(fn ($m) => MealEntryResource::shape($m, $tz))->values(),
            'exercises' => $d['exercises']->map(fn ($e) => ExerciseEntryResource::shape($e, $tz))->values(),
            'water' => $d['water']->map(fn ($w) => WaterEntryResource::shape($w, $tz))->values(),
            'sleep' => $d['sleep']->map(fn ($s) => SleepEntryResource::shape($s, $tz))->values(),
            'schedules' => $d['schedules']->map(fn ($s) => (new ScheduleResource($s))->toArray($request))->values(),
            'daily_metrics' => $d['daily_metrics']->map(fn ($m) => [
                'day' => $m->day->toDateString(),
                'source' => $m->source,
                'steps' => $m->steps === null ? null : (int) $m->steps,
                'active_kcal' => $m->active_kcal === null ? null : (float) $m->active_kcal,
                'distance_km' => $m->distance_km === null ? null : (float) $m->distance_km,
                'floors' => $m->floors === null ? null : (int) $m->floors,
                'resting_hr' => $m->resting_hr === null ? null : (int) $m->resting_hr,
                'avg_hr' => $m->avg_hr === null ? null : (int) $m->avg_hr,
                'hrv_ms' => $m->hrv_ms === null ? null : (float) $m->hrv_ms,
            ])->values(),
            'voice_logs' => $d['voice_logs']->map(fn ($v) => [
                'id' => $v->id,
                'source' => $v->source,
                'transcript' => $v->transcript,
                'status' => $v->status,
                'confirmed' => $v->confirmed,
                'created_at' => $at($v->created_at),
            ])->values(),
            'body_measurements' => $d['body_measurements']->map(fn ($m) => BodyMeasurementResource::shape($m))->values(),
            'lab_results' => $d['lab_results']->map(fn ($r) => LabResultResource::shape($r))->values(),
            'vital_readings' => $d['vital_readings']->map(fn ($r) => VitalReadingResource::shape($r, $tz))->values(),
            'own_foods' => $d['own_foods']->map(fn ($f) => OwnFoodResource::shape($f))->values(),
            'health_consents' => $d['health_consents']->map(fn ($c) => [
                'purpose' => $c->purpose,
                'policy_version' => $c->policy_version,
                'granted_at' => $at($c->granted_at),
                'withdrawn_at' => $at($c->withdrawn_at),
            ])->values(),
        ];
    }
}

<?php

namespace App\Http\Requests\Api\V1;

use Illuminate\Validation\Validator;

/** POST /health-sync/workouts: deduplicated on (source, external_id). */
class SyncWorkoutsRequest extends HealthSyncRequest
{
    protected function rowsKey(): string
    {
        return 'workouts';
    }

    protected function maxRows(): int
    {
        return 200;
    }

    protected function rowRules(): array
    {
        return [
            'external_id' => ['required', 'string', 'max:191', 'distinct'],
            'name' => ['required', 'string', 'max:100'],
            'started_at' => ['required', 'date'],
            'ended_at' => ['required', 'date'],
            'distance_km' => ['nullable', 'numeric', 'min:0', 'max:1000'],
        ];
    }

    /** @return array<int, \Closure> */
    public function after(): array
    {
        return [fn (Validator $v) => $this->checkSpans($v, 24)];
    }
}

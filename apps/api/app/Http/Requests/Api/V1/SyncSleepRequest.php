<?php

namespace App\Http\Requests\Api\V1;

use Illuminate\Validation\Validator;

/** POST /health-sync/sleep: one row per sleep session, deduplicated on (source, external_id). */
class SyncSleepRequest extends HealthSyncRequest
{
    protected function rowsKey(): string
    {
        return 'sessions';
    }

    protected function maxRows(): int
    {
        return 60;
    }

    protected function rowRules(): array
    {
        return [
            'external_id' => ['required', 'string', 'max:191', 'distinct'],
            'started_at' => ['required', 'date'],
            'ended_at' => ['required', 'date'],
            'hours' => ['nullable', 'numeric', 'min:0', 'max:24'],
        ];
    }

    /** @return array<int, \Closure> */
    public function after(): array
    {
        return [fn (Validator $v) => $this->checkSpans($v, 24)];
    }
}

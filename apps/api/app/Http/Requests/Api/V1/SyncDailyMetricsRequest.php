<?php

namespace App\Http\Requests\Api\V1;

/** POST /health-sync/daily-metrics: one row per local day. */
class SyncDailyMetricsRequest extends HealthSyncRequest
{
    protected function rowsKey(): string
    {
        return 'metrics';
    }

    protected function maxRows(): int
    {
        return 62;
    }

    protected function rowRules(): array
    {
        return [
            'day' => ['required', 'date_format:Y-m-d', 'distinct', 'after:2000-01-01',
                'before_or_equal:'.now()->addDay()->toDateString()],
            'steps' => ['nullable', 'integer', 'min:0', 'max:200000'],
            'active_kcal' => ['nullable', 'numeric', 'min:0', 'max:20000'],
            'distance_km' => ['nullable', 'numeric', 'min:0', 'max:1000'],
            'floors' => ['nullable', 'integer', 'min:0', 'max:5000'],
            'resting_hr' => ['nullable', 'integer', 'min:20', 'max:250'],
            'avg_hr' => ['nullable', 'integer', 'min:20', 'max:250'],
            'hrv_ms' => ['nullable', 'numeric', 'min:1', 'max:500'],
        ];
    }
}

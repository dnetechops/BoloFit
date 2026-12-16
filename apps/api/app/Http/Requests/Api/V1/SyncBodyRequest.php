<?php

namespace App\Http\Requests\Api\V1;

/** POST /health-sync/body: a smart scale's weight and body fat, one row per local day. */
class SyncBodyRequest extends HealthSyncRequest
{
    protected function rowsKey(): string
    {
        return 'measurements';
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
            // Same limits as the profile (20-400 kg).
            'weight_kg' => ['nullable', 'numeric', 'min:20', 'max:400'],
            'body_fat_pct' => ['nullable', 'numeric', 'min:2', 'max:75'],
        ];
    }
}

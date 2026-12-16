<?php

namespace App\Http\Requests\Api\V1;

use App\Services\Vitals\VitalCatalog;
use Carbon\CarbonImmutable;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Validator;

/**
 * POST /health-sync/vitals: readings from Apple Health / Health Connect. Each value must be in the
 * kind's unit and plausible limits (VitalCatalog), which catch unit mix-ups; they are not health ranges.
 */
class SyncVitalsRequest extends HealthSyncRequest
{
    protected function rowsKey(): string
    {
        return 'readings';
    }

    protected function maxRows(): int
    {
        return 500;
    }

    protected function rowRules(): array
    {
        return [
            'external_id' => ['required', 'string', 'max:191', 'distinct'],
            'kind' => ['required', 'string', Rule::in(VitalCatalog::keys())],
            'value' => ['required', 'numeric'],
            'value2' => ['nullable', 'numeric'],
            'measured_at' => ['required', 'date', 'after:2000-01-01'],
        ];
    }

    public function after(): array
    {
        return [function (Validator $v) {
            $latest = CarbonImmutable::now()->addHour();
            foreach ((array) $this->input('readings', []) as $i => $r) {
                $spec = VitalCatalog::KINDS[$r['kind'] ?? ''] ?? null;
                if ($spec === null || ! is_numeric($r['value'] ?? null)) {
                    continue; // the row rules report it
                }
                $value = (float) $r['value'];
                if ($value < $spec['min'] || $value > $spec['max']) {
                    $v->errors()->add("readings.$i.value", "Expected {$spec['min']}–{$spec['max']} {$spec['unit']}.");
                }
                $second = $r['value2'] ?? null;
                if (isset($spec['min2'])) {
                    if (! is_numeric($second) || $second < $spec['min2'] || $second > $spec['max2']) {
                        $v->errors()->add("readings.$i.value2", "Diastolic {$spec['min2']}–{$spec['max2']} mmHg is required.");
                    }
                } elseif ($second !== null) {
                    $v->errors()->add("readings.$i.value2", 'Only blood pressure has a second value.');
                }
                try {
                    if (CarbonImmutable::parse((string) ($r['measured_at'] ?? ''))->greaterThan($latest)) {
                        $v->errors()->add("readings.$i.measured_at", 'Cannot be in the future.');
                    }
                } catch (\Throwable) {
                    // the `date` rule reports it
                }
            }
        }];
    }
}

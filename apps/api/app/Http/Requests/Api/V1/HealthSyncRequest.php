<?php

namespace App\Http\Requests\Api\V1;

use App\Services\HealthSync\HealthSyncService;
use Carbon\CarbonImmutable;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Validator;

/** Shared by the three POST /health-sync/* batches: `source` plus a list under rowsKey(). */
abstract class HealthSyncRequest extends FormRequest
{
    abstract protected function rowsKey(): string;

    abstract protected function maxRows(): int;

    /** @return array<string, mixed> rules for one row, keyed without the "rows.*." prefix */
    abstract protected function rowRules(): array;

    public function authorize(): bool
    {
        return $this->user() !== null;
    }

    /** @return array<string, mixed> */
    public function rules(): array
    {
        $key = $this->rowsKey();
        $rules = [
            'source' => ['required', 'string', Rule::in(HealthSyncService::SOURCES)],
            $key => ['required', 'array', 'min:1', 'max:'.$this->maxRows()],
        ];
        foreach ($this->rowRules() as $field => $r) {
            $rules["$key.*.$field"] = $r;
        }

        return $rules;
    }

    public function rows(): array
    {
        return $this->validated($this->rowsKey());
    }

    /** Workouts and sleep: ended_at after started_at, at most $maxHours long, not in the future. */
    protected function checkSpans(Validator $v, float $maxHours): void
    {
        $key = $this->rowsKey();
        $latest = CarbonImmutable::now()->addHour();
        foreach ((array) $this->input($key, []) as $i => $row) {
            try {
                $start = CarbonImmutable::parse((string) ($row['started_at'] ?? ''));
                $end = CarbonImmutable::parse((string) ($row['ended_at'] ?? ''));
            } catch (\Throwable) {
                continue; // the `date` rule reports it
            }
            if ($end->lessThanOrEqualTo($start)) {
                $v->errors()->add("$key.$i.ended_at", 'The end must be after the start.');
            } elseif ($start->diffInSeconds($end) > $maxHours * 3600) {
                $v->errors()->add("$key.$i.ended_at", "At most $maxHours hours long.");
            } elseif ($end->greaterThan($latest)) {
                $v->errors()->add("$key.$i.ended_at", 'The end cannot be in the future.');
            }
        }
    }
}

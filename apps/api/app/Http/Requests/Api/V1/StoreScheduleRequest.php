<?php

namespace App\Http\Requests\Api\V1;

use App\Services\Schedule\ScheduleService;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

/** POST /schedules: a recurring reminder at a local time on some weekdays. */
class StoreScheduleRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user() !== null;
    }

    protected function prepareForValidation(): void
    {
        ScheduleService::prepare($this);
    }

    /** @return array<string, mixed> */
    public function rules(): array
    {
        return [
            'type' => ['required', Rule::in(ScheduleService::TYPES)],
            'label' => ['required', 'string', 'max:50'],
            'time' => ['required', 'date_format:H:i'],
            'days' => ['required', 'array', 'min:1', 'max:7'],
            'days.*' => ['distinct', Rule::in(ScheduleService::DAYS)],
            'active' => ['sometimes', 'boolean'],
        ];
    }
}

<?php

namespace App\Http\Requests\Api\V1;

use App\Services\Schedule\ScheduleService;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

/** PATCH /schedules/{id}: any subset of the fields (e.g. just `active` for the on/off switch). */
class UpdateScheduleRequest extends FormRequest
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
            'type' => ['sometimes', 'required', Rule::in(ScheduleService::TYPES)],
            'label' => ['sometimes', 'required', 'string', 'max:50'],
            'time' => ['sometimes', 'required', 'date_format:H:i'],
            'days' => ['sometimes', 'required', 'array', 'min:1', 'max:7'],
            'days.*' => ['distinct', Rule::in(ScheduleService::DAYS)],
            'active' => ['sometimes', 'required', 'boolean'],
        ];
    }
}

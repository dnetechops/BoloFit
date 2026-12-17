<?php

namespace App\Http\Requests\Api\V1;

use App\Enums\ActivityLevel;
use App\Enums\Sex;
use App\Rules\IanaTimezone;
use App\Services\Timezone\TimezoneNormalizer;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

/** PATCH /me: every field optional; nullable ones can be cleared with null. */
class UpdateProfileRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user() !== null;
    }

    protected function prepareForValidation(): void
    {
        if ($this->has('timezone')) {
            $this->merge(['timezone' => app(TimezoneNormalizer::class)->normalize($this->input('timezone'))]);
        }
    }

    /** @return array<string, mixed> */
    public function rules(): array
    {
        return [
            'name' => ['sometimes', 'required', 'string', 'max:100'],
            'timezone' => ['sometimes', 'required', 'string', new IanaTimezone],
            'height_cm' => ['sometimes', 'nullable', 'numeric', 'between:50,272'],
            'weight_kg' => ['sometimes', 'nullable', 'numeric', 'between:20,400'],
            'date_of_birth' => ['sometimes', 'nullable', 'date_format:Y-m-d', 'after:1900-01-01', 'before:today'],
            'sex' => ['sometimes', 'nullable', Rule::enum(Sex::class)],
            'daily_water_goal_ml' => ['sometimes', 'required', 'integer', 'between:250,10000'],
            'daily_step_goal' => ['sometimes', 'required', 'integer', 'between:500,100000'],
            // null = use the estimate. Bounds only catch typos; the number is the user's call.
            'daily_kcal_goal' => ['sometimes', 'nullable', 'integer', 'between:800,6000'],
            'activity_level' => ['sometimes', 'nullable', Rule::enum(ActivityLevel::class)],
        ];
    }
}

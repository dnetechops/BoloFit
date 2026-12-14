<?php

namespace App\Http\Requests\Api\V1;

use App\Enums\Sex;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

/** PATCH /me: every field optional; nullable ones can be cleared with null. */
class UpdateProfileRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user() !== null;
    }

    /** @return array<string, mixed> */
    public function rules(): array
    {
        return [
            'name' => ['sometimes', 'required', 'string', 'max:100'],
            'timezone' => ['sometimes', 'required', 'string', 'timezone:all'],
            'height_cm' => ['sometimes', 'nullable', 'numeric', 'between:50,272'],
            'weight_kg' => ['sometimes', 'nullable', 'numeric', 'between:20,400'],
            'date_of_birth' => ['sometimes', 'nullable', 'date_format:Y-m-d', 'after:1900-01-01', 'before:today'],
            'sex' => ['sometimes', 'nullable', Rule::enum(Sex::class)],
            'daily_water_goal_ml' => ['sometimes', 'required', 'integer', 'between:250,10000'],
            'daily_step_goal' => ['sometimes', 'required', 'integer', 'between:500,100000'],
        ];
    }
}

<?php

namespace App\Http\Requests\Api\V1;

use Illuminate\Foundation\Http\FormRequest;

/** PATCH /exercises/{id}: fix what was logged. Synced workouts are read-only (409). Any subset of the fields. logged_at is ISO 8601 (no offset = the user's timezone). */
class UpdateExerciseRequest extends FormRequest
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
            'duration_min' => ['sometimes', 'nullable', 'numeric', 'gt:0', 'max:1440'],
            'distance_km' => ['sometimes', 'nullable', 'numeric', 'gt:0', 'max:1000'],
            'sets' => ['sometimes', 'nullable', 'integer', 'between:1,100'],
            'reps' => ['sometimes', 'nullable', 'integer', 'between:1,1000'],
            'weight_kg' => ['sometimes', 'nullable', 'numeric', 'gt:0', 'max:1000'],
            'logged_at' => ['sometimes', 'required', 'date'],
        ];
    }
}

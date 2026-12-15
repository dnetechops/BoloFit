<?php

namespace App\Http\Requests\Api\V1;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

/** PATCH /meals/{id}: change the slot, the time or the items (items replace the old list; kcal is recomputed). Any subset of the fields. logged_at is ISO 8601 (no offset = the user's timezone). */
class UpdateMealRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user() !== null;
    }

    /** @return array<string, mixed> */
    public function rules(): array
    {
        return [
            'meal_slot' => ['sometimes', 'required', Rule::in(['breakfast', 'lunch', 'dinner', 'snack'])],
            'items' => ['sometimes', 'required', 'array', 'min:1', 'max:30'],
            'items.*.name' => ['required', 'string', 'max:100'],
            'items.*.qty' => ['nullable', 'numeric', 'gt:0', 'max:10000'],
            'items.*.unit' => ['nullable', 'string', 'max:20'],
            'logged_at' => ['sometimes', 'required', 'date'],
        ];
    }
}

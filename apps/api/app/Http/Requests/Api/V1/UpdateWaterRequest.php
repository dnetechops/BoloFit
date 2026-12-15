<?php

namespace App\Http\Requests\Api\V1;

use Illuminate\Foundation\Http\FormRequest;

/** PATCH /water/{id}: change the amount or the time. Any subset of the fields. logged_at is ISO 8601 (no offset = the user's timezone). */
class UpdateWaterRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user() !== null;
    }

    /** @return array<string, mixed> */
    public function rules(): array
    {
        return [
            'ml' => ['sometimes', 'required', 'integer', 'between:1,10000'],
            'logged_at' => ['sometimes', 'required', 'date'],
        ];
    }
}

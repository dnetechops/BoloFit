<?php

namespace App\Http\Requests\Api\V1;

use Illuminate\Foundation\Http\FormRequest;

/** PATCH /sleep/{id}: change the hours or the time. Synced sleep is read-only (409). Any subset of the fields. logged_at is ISO 8601 (no offset = the user's timezone). */
class UpdateSleepRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user() !== null;
    }

    /** @return array<string, mixed> */
    public function rules(): array
    {
        return [
            'hours' => ['sometimes', 'required', 'numeric', 'gt:0', 'max:24'],
            'logged_at' => ['sometimes', 'required', 'date'],
        ];
    }
}

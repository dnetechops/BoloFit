<?php

namespace App\Http\Requests\Api\V1;

use App\Rules\IanaTimezone;
use App\Services\Timezone\TimezoneNormalizer;
use Illuminate\Foundation\Http\FormRequest;

/**
 * GET /meals/frequent and POST /meals/frequent/{key}/draft. `timezone` is the device's (optional;
 * default the profile's): it picks which meal slot comes first and the draft's local time.
 */
class FrequentMealsRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user() !== null;
    }

    protected function prepareForValidation(): void
    {
        if ($this->filled('timezone')) {
            $this->merge(['timezone' => app(TimezoneNormalizer::class)->normalize($this->input('timezone'))]);
        }
    }

    /** @return array<string, mixed> */
    public function rules(): array
    {
        return ['timezone' => ['nullable', 'string', new IanaTimezone]];
    }

    public function timezone(): string
    {
        return $this->validated('timezone') ?? $this->user()->timezone ?? 'UTC';
    }
}

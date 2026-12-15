<?php

namespace App\Http\Requests\Api\V1;

use App\Rules\IanaTimezone;
use App\Services\Timezone\TimezoneNormalizer;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rules\Password;

class RegisterRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    protected function prepareForValidation(): void
    {
        if ($this->has('timezone')) {
            $this->merge(['timezone' => app(TimezoneNormalizer::class)->normalize($this->input('timezone'))]);
        }
        if (is_string($this->input('email'))) {
            $this->merge(['email' => mb_strtolower(trim($this->input('email')))]);
        }
    }

    /** @return array<string, mixed> */
    public function rules(): array
    {
        return [
            'name' => ['required', 'string', 'max:100'],
            'email' => ['required', 'string', 'email', 'max:255', 'unique:users,email'],
            'password' => ['required', 'string', Password::min(8)],
            'timezone' => ['required', 'string', new IanaTimezone],
            'device_name' => ['nullable', 'string', 'max:100'],
        ];
    }
}

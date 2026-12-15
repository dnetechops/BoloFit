<?php

namespace App\Http\Requests\Web;

use App\Services\Waitlist\WaitlistRedirect;
use App\Services\Waitlist\WaitlistService;
use Illuminate\Contracts\Validation\Validator;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Http\Exceptions\HttpResponseException;
use Illuminate\Validation\Rule;

/**
 * The landing page is static (no session), so errors can't be flashed:
 * a failed submit redirects back with ?waitlist=invalid and the page shows the message.
 */
class JoinWaitlistRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    protected function prepareForValidation(): void
    {
        $this->merge([
            'email' => mb_strtolower(trim((string) $this->input('email'))),
            'platform' => $this->input('platform', 'both'),
        ]);
    }

    public function rules(): array
    {
        return [
            'email' => ['required', 'string', 'max:254', 'email:rfc'],
            'platform' => ['required', Rule::in(WaitlistService::PLATFORMS)],
            'source' => ['nullable', Rule::in(WaitlistService::SOURCES)],
            // Honeypot: hidden from people, bots fill it in. Checked in the controller.
            'website' => ['nullable', 'string', 'max:255'],
        ];
    }

    public function isBot(): bool
    {
        return filled($this->input('website'));
    }

    protected function failedValidation(Validator $validator): void
    {
        throw new HttpResponseException(redirect()->to(WaitlistRedirect::to('invalid', $this->input('source'))));
    }
}

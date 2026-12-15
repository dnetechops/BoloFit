<?php

namespace App\Http\Requests\Api\V1;

/** POST /health-profile/consent: both boxes must be ticked by the user (clear affirmative action). */
class GrantHealthConsentRequest extends AuthenticatedRequest
{
    /** @return array<string, mixed> */
    public function rules(): array
    {
        return [
            'accept' => ['required', 'accepted'],
            'adult' => ['required', 'accepted'],
        ];
    }

    /** @return array<string, string> */
    public function messages(): array
    {
        return [
            'accept.accepted' => 'Tick the box to agree to how we use your lab results.',
            'adult.accepted' => 'You must be 18 or older to add lab results.',
        ];
    }
}

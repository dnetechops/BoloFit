<?php

namespace App\Http\Requests\Api\V1;

/**
 * POST /health-profile/consent: both boxes must be ticked by the user (clear affirmative action).
 * One consent per purpose (lab_results, the default, or vitals).
 */
class GrantHealthConsentRequest extends HealthConsentPurposeRequest
{
    /** @return array<string, mixed> */
    public function rules(): array
    {
        return parent::rules() + [
            'accept' => ['required', 'accepted'],
            'adult' => ['required', 'accepted'],
        ];
    }

    /** @return array<string, string> */
    public function messages(): array
    {
        $what = $this->input('purpose') === 'vitals' ? 'vitals' : 'lab results';

        return [
            'accept.accepted' => "Tick the box to agree to how we use your $what.",
            'adult.accepted' => "You must be 18 or older to add $what.",
        ];
    }
}

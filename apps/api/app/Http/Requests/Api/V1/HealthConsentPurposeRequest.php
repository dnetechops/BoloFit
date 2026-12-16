<?php

namespace App\Http\Requests\Api\V1;

use App\Services\HealthProfile\HealthConsentService;
use Illuminate\Validation\Rule;

/** GET / DELETE /health-profile/consent: which consent (?purpose=lab_results|vitals, default lab_results). */
class HealthConsentPurposeRequest extends AuthenticatedRequest
{
    /** @return array<string, mixed> */
    public function rules(): array
    {
        return ['purpose' => ['sometimes', 'string', Rule::in(HealthConsentService::PURPOSES)]];
    }

    public function purpose(): string
    {
        return (string) $this->input('purpose', HealthConsentService::PURPOSE);
    }
}

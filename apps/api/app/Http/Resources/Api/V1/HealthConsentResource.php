<?php

namespace App\Http\Resources\Api\V1;

use App\Models\HealthConsent;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** Schema HealthConsent. Wraps the active consent, or null when there is none. */
class HealthConsentResource extends JsonResource
{
    public function __construct(?HealthConsent $consent, public string $purpose = 'lab_results')
    {
        parent::__construct($consent);
    }

    /** @return array<string, mixed> */
    public function toArray(Request $request): array
    {
        /** @var HealthConsent|null $c */
        $c = $this->resource;

        return [
            'purpose' => $this->purpose,
            'granted' => $c !== null,
            'granted_at' => $c?->granted_at?->toIso8601String(),
            'policy_version' => $c?->policy_version,
            'current_version' => (string) config('health.consent_version'),
        ];
    }
}

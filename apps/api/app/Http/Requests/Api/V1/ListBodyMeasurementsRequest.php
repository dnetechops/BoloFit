<?php

namespace App\Http\Requests\Api\V1;

use App\Services\HealthProfile\BodyMeasurementService;
use Illuminate\Validation\Rule;

class ListBodyMeasurementsRequest extends AuthenticatedRequest
{
    /** @return array<string, mixed> */
    public function rules(): array
    {
        return [
            'kind' => ['sometimes', Rule::in(BodyMeasurementService::ALL_KINDS)],
            'days' => ['sometimes', 'integer', 'between:7,3650'],
        ];
    }
}

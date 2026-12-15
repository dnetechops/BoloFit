<?php

namespace App\Http\Requests\Api\V1;

use App\Services\HealthProfile\BiomarkerCatalog;
use Illuminate\Validation\Rule;

class ListLabResultsRequest extends AuthenticatedRequest
{
    /** @return array<string, mixed> */
    public function rules(): array
    {
        return ['marker' => ['sometimes', 'string', Rule::in(BiomarkerCatalog::keys())]];
    }
}

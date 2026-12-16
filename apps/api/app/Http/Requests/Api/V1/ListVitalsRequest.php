<?php

namespace App\Http\Requests\Api\V1;

use App\Services\Vitals\VitalCatalog;
use Illuminate\Validation\Rule;

class ListVitalsRequest extends AuthenticatedRequest
{
    /** @return array<string, mixed> */
    public function rules(): array
    {
        return [
            'kind' => ['sometimes', 'string', Rule::in(VitalCatalog::keys())],
            'days' => ['sometimes', 'integer', 'between:1,365'],
        ];
    }
}

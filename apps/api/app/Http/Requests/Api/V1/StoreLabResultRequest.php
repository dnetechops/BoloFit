<?php

namespace App\Http\Requests\Api\V1;

use App\Services\HealthProfile\BiomarkerCatalog;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Validator;

/** POST /lab-results. Values are taken as printed on the report; the unit must suit the marker. */
class StoreLabResultRequest extends AuthenticatedRequest
{
    protected bool $partial = false;

    /** @return array<string, mixed> */
    public function rules(): array
    {
        $req = $this->partial ? 'sometimes' : 'required';

        return [
            // Create only: "scan" = numbers read from a report photo on the phone (the photo never comes here).
            ...($this->partial ? [] : ['source' => ['sometimes', Rule::in(['manual', 'scan'])]]),
            'marker' => [$req, 'string', Rule::in(BiomarkerCatalog::keys())],
            'value' => [$req, 'numeric', 'gt:0', 'max:100000'],
            'unit' => [$req, 'string', 'max:16'],
            'taken_on' => [$req, 'date_format:Y-m-d', 'after:1900-01-01', 'before_or_equal:'.now()->addDay()->toDateString()],
            'ref_low' => ['sometimes', 'nullable', 'numeric', 'gte:0', 'max:100000'],
            'ref_high' => ['sometimes', 'nullable', 'numeric', 'gt:0', 'max:100000'],
            'lab_name' => ['sometimes', 'nullable', 'string', 'max:100'],
            'note' => ['sometimes', 'nullable', 'string', 'max:500'],
        ];
    }

    /** The unit must be one the marker is printed in; the range must be low < high. */
    public function after(): array
    {
        return [function (Validator $v) {
            if ($this->has('marker') && ! $this->has('unit')) {
                $v->errors()->add('unit', 'Give the unit with the test.');
            }
            $marker = $this->input('marker', $this->existingMarker());
            if ($this->has('unit') && is_string($marker) && BiomarkerCatalog::exists($marker)
                && ! in_array($this->input('unit'), BiomarkerCatalog::units($marker), true)) {
                $v->errors()->add('unit', 'Use one of: '.implode(', ', BiomarkerCatalog::units($marker)).'.');
            }
            $low = $this->input('ref_low');
            $high = $this->input('ref_high');
            if (is_numeric($low) && is_numeric($high) && (float) $low >= (float) $high) {
                $v->errors()->add('ref_high', 'The top of the range must be above the bottom.');
            }
        }];
    }

    protected function existingMarker(): ?string
    {
        return null;
    }
}

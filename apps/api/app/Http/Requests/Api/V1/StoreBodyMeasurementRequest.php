<?php

namespace App\Http\Requests\Api\V1;

use App\Services\HealthProfile\BodyMeasurementService;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Validator;

/**
 * POST /body-measurements. The app may send imperial units (lb, in): we store metric.
 * Limits match the profile's (weight 20-400 kg, waist 30-300 cm) after conversion.
 */
class StoreBodyMeasurementRequest extends AuthenticatedRequest
{
    public const UNITS = ['weight' => ['kg' => 1.0, 'lb' => 0.45359237], 'waist' => ['cm' => 1.0, 'in' => 2.54]];

    private const LIMITS = ['weight' => [20, 400], 'waist' => [30, 300]];

    /** @return array<string, mixed> */
    public function rules(): array
    {
        return [
            'kind' => ['required', Rule::in(BodyMeasurementService::KINDS)],
            'value' => ['required', 'numeric', 'gt:0'],
            'unit' => ['sometimes', 'string'],
            'measured_on' => ['sometimes', 'date_format:Y-m-d', 'after:1900-01-01', 'before_or_equal:'.now()->addDay()->toDateString()],
        ];
    }

    public function after(): array
    {
        return [function (Validator $v) {
            $kind = $this->input('kind');
            if (! isset(self::UNITS[$kind]) || $v->errors()->hasAny(['kind', 'value'])) {
                return;
            }
            $unit = $this->input('unit', array_key_first(self::UNITS[$kind]));
            if (! isset(self::UNITS[$kind][$unit])) {
                $v->errors()->add('unit', 'Use one of: '.implode(', ', array_keys(self::UNITS[$kind])).'.');

                return;
            }
            [$min, $max] = self::LIMITS[$kind];
            $metric = $this->metricValue();
            if ($metric < $min || $metric > $max) {
                $v->errors()->add('value', $kind === 'weight'
                    ? 'Enter a weight between 20 and 400 kg (44–880 lb).'
                    : 'Enter a waist between 30 and 300 cm (12–118 in).');
            }
        }];
    }

    /** The value in kg / cm. */
    public function metricValue(): float
    {
        $kind = $this->input('kind');
        $unit = $this->input('unit', array_key_first(self::UNITS[$kind]));

        return (float) $this->input('value') * self::UNITS[$kind][$unit];
    }
}

<?php

namespace App\Http\Resources\Api\V1;

use App\Models\LabResult;
use App\Services\HealthProfile\BiomarkerCatalog;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** Schema LabResult. `flag` compares the value only with the range the lab printed (null without one). */
class LabResultResource extends JsonResource
{
    /** @return array<string, mixed> */
    public function toArray(Request $request): array
    {
        return self::shape($this->resource);
    }

    /** @return array<string, mixed> */
    public static function shape(LabResult $r): array
    {
        return [
            'id' => $r->id,
            'marker' => $r->marker,
            'value' => $r->value,
            'unit' => $r->unit,
            'value_std' => $r->value_std,
            'standard_unit' => BiomarkerCatalog::standardUnit($r->marker),
            'ref_low' => $r->ref_low,
            'ref_high' => $r->ref_high,
            'flag' => self::flag($r),
            'taken_on' => $r->taken_on->toDateString(),
            'lab_name' => $r->lab_name,
            'note' => $r->note,
            'source' => $r->source,
        ];
    }

    /** below | within | above the lab's own range, or null if the report gave no range. */
    public static function flag(LabResult $r): ?string
    {
        if ($r->ref_low === null && $r->ref_high === null) {
            return null;
        }

        return match (true) {
            $r->ref_low !== null && $r->value < $r->ref_low => 'below',
            $r->ref_high !== null && $r->value > $r->ref_high => 'above',
            default => 'within',
        };
    }
}

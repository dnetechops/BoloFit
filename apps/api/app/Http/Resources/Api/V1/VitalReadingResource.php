<?php

namespace App\Http\Resources\Api\V1;

use App\Models\VitalReading;
use App\Services\Vitals\VitalCatalog;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** One vital reading (schema VitalReading). Raw value and unit only: no ranges, flags or advice. */
class VitalReadingResource extends JsonResource
{
    /** @return array<string, mixed> */
    public function toArray(Request $request): array
    {
        return self::shape($this->resource, $request->user()?->timezone ?: 'UTC');
    }

    /** @return array<string, mixed> */
    public static function shape(VitalReading $r, string $tz): array
    {
        return [
            'id' => $r->id,
            'kind' => $r->kind,
            'value' => $r->value,
            'value2' => $r->value2,
            'unit' => VitalCatalog::unit($r->kind),
            'measured_at' => $r->measured_at->copy()->setTimezone($tz)->toIso8601String(),
            'source' => $r->source,
        ];
    }
}

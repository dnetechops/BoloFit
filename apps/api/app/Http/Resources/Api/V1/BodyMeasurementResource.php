<?php

namespace App\Http\Resources\Api\V1;

use App\Models\BodyMeasurement;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** Schema BodyMeasurement. Always metric (kg, cm); the app shows lb / in if the user prefers. */
class BodyMeasurementResource extends JsonResource
{
    /** @return array<string, mixed> */
    public function toArray(Request $request): array
    {
        return self::shape($this->resource);
    }

    /** @return array<string, mixed> */
    public static function shape(BodyMeasurement $m): array
    {
        return [
            'id' => $m->id,
            'kind' => $m->kind,
            'value' => $m->value,
            'unit' => match ($m->kind) {
                'weight' => 'kg', 'body_fat' => '%', default => 'cm'
            },
            'measured_on' => $m->measured_on->toDateString(),
            'source' => $m->source,
        ];
    }
}

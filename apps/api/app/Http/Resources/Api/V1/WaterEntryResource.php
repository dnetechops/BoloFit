<?php

namespace App\Http\Resources\Api\V1;

use App\Models\WaterEntry;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** One saved glass of water (schema LoggedWater). Times are in the user's timezone. */
class WaterEntryResource extends JsonResource
{
    /** @return array<string, mixed> */
    public function toArray(Request $request): array
    {
        return self::shape($this->resource, $request->user()?->timezone ?: 'UTC');
    }

    /** @return array<string, mixed> */
    public static function shape(WaterEntry $w, string $tz): array
    {
        return [
            'id' => $w->id,
            'ml' => (int) $w->ml,
            'logged_at' => $w->logged_at?->copy()->setTimezone($tz)->toIso8601String(),
        ];
    }
}

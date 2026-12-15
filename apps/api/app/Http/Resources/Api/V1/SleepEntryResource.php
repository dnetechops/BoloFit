<?php

namespace App\Http\Resources\Api\V1;

use App\Models\SleepEntry;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** One saved sleep entry (schema LoggedSleep). Times are in the user's timezone. */
class SleepEntryResource extends JsonResource
{
    /** @return array<string, mixed> */
    public function toArray(Request $request): array
    {
        return self::shape($this->resource, $request->user()?->timezone ?: 'UTC');
    }

    /** @return array<string, mixed> */
    public static function shape(SleepEntry $s, string $tz): array
    {
        return [
            'id' => $s->id,
            'hours' => (float) $s->hours,
            'logged_at' => $s->logged_at?->copy()->setTimezone($tz)->toIso8601String(),
            'source' => $s->source,
        ];
    }
}

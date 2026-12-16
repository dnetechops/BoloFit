<?php

namespace App\Http\Resources\Api\V1;

use App\Models\ExerciseEntry;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** One saved exercise (schema LoggedExercise). Times are in the user's timezone. */
class ExerciseEntryResource extends JsonResource
{
    /** @return array<string, mixed> */
    public function toArray(Request $request): array
    {
        return self::shape($this->resource, $request->user()?->timezone ?: 'UTC');
    }

    /** @return array<string, mixed> */
    public static function shape(ExerciseEntry $e, string $tz, ?int $matchedTo = null): array
    {
        $num = fn ($v) => $v === null ? null : (float) $v;

        return [
            'id' => $e->id,
            'name' => $e->name,
            'logged_at' => $e->logged_at?->copy()->setTimezone($tz)->toIso8601String(),
            'duration_min' => $num($e->duration_min),
            'distance_km' => $num($e->distance_km),
            'sets' => $e->sets === null ? null : (int) $e->sets,
            'reps' => $e->reps === null ? null : (int) $e->reps,
            'weight_kg' => $num($e->weight_kg),
            'source' => $e->source,
            // Id of the synced workout this entry duplicates; it is then left out of totals.
            'matched_to' => $matchedTo,
        ];
    }
}

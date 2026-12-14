<?php

namespace App\Http\Resources\Api\V1;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Result of POST /voice-logs/{id}/confirm: ids of the rows written.
 * Wraps ['log' => VoiceLog, 'saved' => VoiceLogCommitter output].
 */
class VoiceLogConfirmationResource extends JsonResource
{
    /** @return array<string, mixed> */
    public function toArray(Request $request): array
    {
        $saved = $this->resource['saved'];

        return [
            'id' => $this->resource['log']->id,
            'status' => $this->resource['log']->status,
            'saved' => [
                'meals' => $saved['meals'] ?? [],
                'exercises' => $saved['exercises'] ?? [],
                'water' => $saved['water'] ?? [],
                'sleep' => $saved['sleep'] ?? [],
                'schedules' => $saved['schedules'] ?? [],
            ],
        ];
    }
}

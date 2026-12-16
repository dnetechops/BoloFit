<?php

namespace App\Http\Resources\Api\V1;

use App\Models\VoiceLog;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * A voice/text log and its draft (schema VoiceLog in openapi.yaml).
 * `draft` = voice-log.schema.json output enriched with kcal per item (FoodMatcher).
 *
 * @mixin VoiceLog
 */
class VoiceLogResource extends JsonResource
{
    /** @return array<string, mixed> */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'source' => $this->source,
            'origin' => $this->origin, // "repeat" = a tapped usual meal (no Groq); null otherwise
            'status' => $this->status,
            'transcript' => $this->transcript,
            'timezone' => $this->timezone,
            'draft' => $this->parsed,
            'created_at' => $this->created_at?->toIso8601String(),
        ];
    }
}

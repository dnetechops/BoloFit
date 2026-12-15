<?php

namespace App\Http\Resources\Api\V1;

use App\Models\Schedule;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * A recurring reminder (schema Schedule in openapi.yaml).
 *
 * @mixin Schedule
 */
class ScheduleResource extends JsonResource
{
    /** @return array<string, mixed> */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'type' => $this->type,
            'label' => $this->label,
            // DB `time` columns come back as HH:MM:SS; the contract is HH:MM. Null = no fixed time (no reminder).
            'time' => $this->time === null ? null : substr((string) $this->time, 0, 5),
            'days' => array_values($this->days ?? []),
            'active' => (bool) $this->active,
            'updated_at' => $this->updated_at?->toIso8601String(),
        ];
    }
}

<?php

namespace App\Http\Resources\Api\V1;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** Result of one health-sync batch (schema HealthSyncResult). */
class HealthSyncResultResource extends JsonResource
{
    /** @return array<string, int> */
    public function toArray(Request $request): array
    {
        return [
            'received' => $this->resource['received'],
            'created' => $this->resource['created'],
            'updated' => $this->resource['updated'],
        ];
    }
}

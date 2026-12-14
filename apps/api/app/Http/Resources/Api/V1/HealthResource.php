<?php

namespace App\Http\Resources\Api\V1;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @property array{status: string, app: string, version: string} $resource */
class HealthResource extends JsonResource
{
    /** Flat body: {status, app, version} (no "data" envelope). */
    public static $wrap = null;

    /** @return array<string, string> */
    public function toArray(Request $request): array
    {
        return [
            'status' => $this->resource['status'],
            'app' => $this->resource['app'],
            'version' => $this->resource['version'],
        ];
    }
}

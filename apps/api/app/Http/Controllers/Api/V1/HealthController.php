<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Api\V1\HealthRequest;
use App\Http\Resources\Api\V1\HealthResource;

class HealthController extends Controller
{
    public function __invoke(HealthRequest $request): HealthResource
    {
        return new HealthResource([
            'status' => 'ok',
            'app' => config('app.name'),
            'version' => config('app.version'),
        ]);
    }
}

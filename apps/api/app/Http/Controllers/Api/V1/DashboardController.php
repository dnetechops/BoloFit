<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Api\V1\ShowDashboardRequest;
use App\Http\Resources\Api\V1\DashboardResource;
use App\Services\Dashboard\DashboardService;

class DashboardController extends Controller
{
    /** GET /dashboard/today: the Today screen in one call. */
    public function today(ShowDashboardRequest $request, DashboardService $dashboard): DashboardResource
    {
        return DashboardResource::make($dashboard->today($request->user()));
    }
}

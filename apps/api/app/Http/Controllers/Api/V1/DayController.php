<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Api\V1\ShowDayRequest;
use App\Http\Resources\Api\V1\DayResource;
use App\Services\Diary\DayService;

class DayController extends Controller
{
    /** GET /days/{date}: what the user logged on that local day ("today" = profile timezone). */
    public function show(ShowDayRequest $request, DayService $days): DayResource
    {
        return DayResource::make($days->forDate($request->user(), $request->validated('date')));
    }
}

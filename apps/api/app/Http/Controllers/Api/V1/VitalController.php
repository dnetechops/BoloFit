<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Api\V1\ListVitalsRequest;
use App\Http\Resources\Api\V1\VitalReadingResource;
use App\Services\Vitals\VitalService;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

/** GET /vitals: the user's own readings; 403 health_consent_required without `vitals` consent. */
class VitalController extends Controller
{
    public function index(ListVitalsRequest $request, VitalService $vitals): AnonymousResourceCollection
    {
        return VitalReadingResource::collection(
            $vitals->list($request->user(), $request->validated('kind'), (int) $request->validated('days', 90)),
        );
    }
}

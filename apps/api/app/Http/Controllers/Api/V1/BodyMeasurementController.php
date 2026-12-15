<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Api\V1\AuthenticatedRequest;
use App\Http\Requests\Api\V1\ListBodyMeasurementsRequest;
use App\Http\Requests\Api\V1\StoreBodyMeasurementRequest;
use App\Http\Resources\Api\V1\BodyMeasurementResource;
use App\Services\HealthProfile\BodyMeasurementService;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Http\Response;

/** Weight and waist history. One value per kind per day; posting the same day replaces it. */
class BodyMeasurementController extends Controller
{
    public function index(ListBodyMeasurementsRequest $request, BodyMeasurementService $m): AnonymousResourceCollection
    {
        $user = $request->user();
        $days = $request->validated('days');
        $from = $days ? CarbonImmutable::now($user->timezone ?: 'UTC')->subDays((int) $days - 1)->startOfDay() : null;

        return BodyMeasurementResource::collection($m->list($user, $request->validated('kind', 'weight'), $from));
    }

    public function store(StoreBodyMeasurementRequest $request, BodyMeasurementService $m): JsonResponse
    {
        [$row, $created] = $m->record(
            $request->user(),
            $request->validated('kind'),
            $request->metricValue(),
            $request->validated('measured_on'),
        );

        return BodyMeasurementResource::make($row)->response()->setStatusCode($created ? 201 : 200);
    }

    public function destroy(AuthenticatedRequest $request, int $id, BodyMeasurementService $m): Response
    {
        $user = $request->user();
        $m->delete($user, $m->find($user, $id));

        return response()->noContent();
    }
}

<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Api\V1\AuthenticatedRequest;
use App\Http\Requests\Api\V1\ListLabResultsRequest;
use App\Http\Requests\Api\V1\StoreLabResultRequest;
use App\Http\Requests\Api\V1\UpdateLabResultRequest;
use App\Http\Resources\Api\V1\LabResultResource;
use App\Services\HealthProfile\LabResultService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Http\Response;

/** The signed-in user's lab results. Every action needs active consent (403 health_consent_required). */
class LabResultController extends Controller
{
    public function index(ListLabResultsRequest $request, LabResultService $labs): AnonymousResourceCollection
    {
        return LabResultResource::collection($labs->list($request->user(), $request->validated('marker')));
    }

    public function store(StoreLabResultRequest $request, LabResultService $labs): JsonResponse
    {
        return LabResultResource::make($labs->create($request->user(), $request->validated()))
            ->response()->setStatusCode(201);
    }

    public function update(UpdateLabResultRequest $request, int $id, LabResultService $labs): LabResultResource
    {
        return LabResultResource::make($labs->update($labs->find($request->user(), $id), $request->validated()));
    }

    public function destroy(AuthenticatedRequest $request, int $id, LabResultService $labs): Response
    {
        $labs->delete($labs->find($request->user(), $id));

        return response()->noContent();
    }
}

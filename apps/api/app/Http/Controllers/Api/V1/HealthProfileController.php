<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Api\V1\AuthenticatedRequest;
use App\Http\Requests\Api\V1\GrantHealthConsentRequest;
use App\Http\Resources\Api\V1\BiomarkerResource;
use App\Http\Resources\Api\V1\HealthConsentResource;
use App\Services\HealthProfile\BiomarkerCatalog;
use App\Services\HealthProfile\HealthConsentService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Http\Response;

/** The lab-test catalog and the separate consent lab results need. */
class HealthProfileController extends Controller
{
    public function biomarkers(AuthenticatedRequest $request): AnonymousResourceCollection
    {
        return BiomarkerResource::collection(BiomarkerCatalog::all());
    }

    public function consent(AuthenticatedRequest $request, HealthConsentService $consents): HealthConsentResource
    {
        return new HealthConsentResource($consents->active($request->user()));
    }

    public function grant(GrantHealthConsentRequest $request, HealthConsentService $consents): JsonResponse
    {
        return (new HealthConsentResource($consents->grant($request->user())))->response()->setStatusCode(201);
    }

    /** Withdraws consent and erases every lab result. */
    public function withdraw(AuthenticatedRequest $request, HealthConsentService $consents): Response
    {
        $consents->withdraw($request->user());

        return response()->noContent();
    }
}

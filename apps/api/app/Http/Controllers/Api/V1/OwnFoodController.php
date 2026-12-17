<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Api\V1\AuthenticatedRequest;
use App\Http\Requests\Api\V1\StoreOwnFoodRequest;
use App\Http\Resources\Api\V1\OwnFoodResource;
use App\Services\Nutrition\OwnFoods;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Http\Response;

/** The user's own calories for foods we don't know (M26). Only ever their own. */
class OwnFoodController extends Controller
{
    public function index(AuthenticatedRequest $request, OwnFoods $foods): AnonymousResourceCollection
    {
        return OwnFoodResource::collection($foods->forUser($request->user()));
    }

    /** Add or replace; also fills that food's unknown calories in saved meals (meta.meals_updated). */
    public function store(StoreOwnFoodRequest $request, OwnFoods $foods): JsonResponse
    {
        $r = $foods->save($request->user(), $request->string('name'), $request->input('unit'), (float) $request->input('kcal'));

        return OwnFoodResource::make($r['food'])
            ->additional(['meta' => ['meals_updated' => $r['meals_updated']]])
            ->response()->setStatusCode($r['created'] ? 201 : 200);
    }

    public function destroy(AuthenticatedRequest $request, int $id, OwnFoods $foods): Response
    {
        $foods->delete($request->user(), $id);

        return response()->noContent();
    }
}

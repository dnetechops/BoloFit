<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Api\V1\FrequentMealsRequest;
use App\Http\Resources\Api\V1\FrequentMealResource;
use App\Http\Resources\Api\V1\VoiceLogResource;
use App\Services\VoiceLog\FrequentMeals;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

/** Usual meals as one-tap chips on the Log tab (M19). No Groq call. */
class FrequentMealController extends Controller
{
    /** GET /meals/frequent: up to 5 of the user's usual meals. */
    public function index(FrequentMealsRequest $request, FrequentMeals $meals): AnonymousResourceCollection
    {
        return FrequentMealResource::collection($meals->forUser($request->user(), $request->timezone()));
    }

    /** POST /meals/frequent/{key}/draft: a draft for the card, confirmed with POST /voice-logs/{id}/confirm. */
    public function draft(FrequentMealsRequest $request, string $key, FrequentMeals $meals): JsonResponse
    {
        $log = $meals->draft($request->user(), $key, $request->timezone());

        return VoiceLogResource::make($log)->response()->setStatusCode(200);
    }
}

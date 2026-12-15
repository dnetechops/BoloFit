<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Api\V1\AuthenticatedRequest;
use App\Http\Requests\Api\V1\StoreScheduleRequest;
use App\Http\Requests\Api\V1\UpdateScheduleRequest;
use App\Http\Resources\Api\V1\ScheduleResource;
use App\Models\Schedule;
use App\Services\Schedule\ScheduleService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Http\Response;

/** The signed-in user's reminders. Ids are always looked up inside the user's own schedules. */
class ScheduleController extends Controller
{
    public function index(AuthenticatedRequest $request, ScheduleService $schedules): AnonymousResourceCollection
    {
        return ScheduleResource::collection($schedules->list($request->user()));
    }

    public function store(StoreScheduleRequest $request, ScheduleService $schedules): JsonResponse
    {
        return ScheduleResource::make($schedules->create($request->user(), $request->validated()))
            ->response()->setStatusCode(201);
    }

    public function update(UpdateScheduleRequest $request, int $schedule, ScheduleService $schedules): ScheduleResource
    {
        return ScheduleResource::make($schedules->update($this->own($request, $schedule), $request->validated()));
    }

    public function destroy(AuthenticatedRequest $request, int $schedule, ScheduleService $schedules): Response
    {
        $schedules->delete($this->own($request, $schedule));

        return response()->noContent();
    }

    private function own(AuthenticatedRequest|UpdateScheduleRequest $request, int $id): Schedule
    {
        return $request->user()->schedules()->findOrFail($id);
    }
}

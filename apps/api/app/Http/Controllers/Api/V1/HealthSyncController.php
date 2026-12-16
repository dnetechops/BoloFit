<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Api\V1\SyncBodyRequest;
use App\Http\Requests\Api\V1\SyncDailyMetricsRequest;
use App\Http\Requests\Api\V1\SyncSleepRequest;
use App\Http\Requests\Api\V1\SyncWorkoutsRequest;
use App\Http\Resources\Api\V1\HealthSyncResultResource;
use App\Services\HealthSync\HealthSyncService;

/** POST /health-sync/*: idempotent batches from HealthKit / Health Connect. */
class HealthSyncController extends Controller
{
    public function __construct(private HealthSyncService $sync) {}

    public function dailyMetrics(SyncDailyMetricsRequest $r): HealthSyncResultResource
    {
        return HealthSyncResultResource::make($this->sync->dailyMetrics($r->user(), $r->validated('source'), $r->rows()));
    }

    public function workouts(SyncWorkoutsRequest $r): HealthSyncResultResource
    {
        return HealthSyncResultResource::make($this->sync->workouts($r->user(), $r->validated('source'), $r->rows()));
    }

    public function sleep(SyncSleepRequest $r): HealthSyncResultResource
    {
        return HealthSyncResultResource::make($this->sync->sleep($r->user(), $r->validated('source'), $r->rows()));
    }

    public function body(SyncBodyRequest $r): HealthSyncResultResource
    {
        return HealthSyncResultResource::make($this->sync->body($r->user(), $r->validated('source'), $r->rows()));
    }
}

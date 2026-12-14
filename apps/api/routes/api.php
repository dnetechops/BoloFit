<?php

use App\Http\Controllers\Api\V1\VoiceLogController;
use Illuminate\Support\Facades\Route;

Route::prefix('v1')->middleware('auth:sanctum')->group(function () {
    // Voice/text logging. Throttled: every call costs Groq tokens.
    Route::middleware('throttle:voice-log')->group(function () {
        Route::post('voice-logs', [VoiceLogController::class, 'store']);
    });
    Route::post('voice-logs/{voiceLog}/confirm', [VoiceLogController::class, 'confirm']);

    // TODO next: schedules CRUD, health sync (HealthKit/Health Connect batches), dashboard, exercises.
});

/*
 * Register the limiter in AppServiceProvider::boot():
 *
 * RateLimiter::for('voice-log', fn (Request $r) => [
 *     Limit::perMinute(10)->by($r->user()->id),
 *     Limit::perDay(150)->by($r->user()->id),
 * ]);
 */

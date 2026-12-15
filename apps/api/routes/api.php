<?php

use App\Http\Controllers\Api\V1\AuthController;
use App\Http\Controllers\Api\V1\DayController;
use App\Http\Controllers\Api\V1\HealthController;
use App\Http\Controllers\Api\V1\MeController;
use App\Http\Controllers\Api\V1\ScheduleController;
use App\Http\Controllers\Api\V1\VoiceLogController;
use Illuminate\Support\Facades\Route;

// Public: liveness check used by the app's home screen and uptime monitors.
Route::get('v1/health', HealthController::class);

// Public auth. Throttled to slow down credential stuffing (limiters in AppServiceProvider).
Route::prefix('v1/auth')->group(function () {
    Route::post('register', [AuthController::class, 'register'])->middleware('throttle:register');
    Route::post('login', [AuthController::class, 'login'])->middleware('throttle:login');
});

Route::prefix('v1')->middleware('auth:sanctum')->group(function () {
    Route::post('auth/logout', [AuthController::class, 'logout']);
    Route::get('me', [MeController::class, 'show']);
    Route::patch('me', [MeController::class, 'update']);

    // Voice/text logging. Throttled: every call costs Groq tokens.
    Route::middleware('throttle:voice-log')->group(function () {
        Route::post('voice-logs', [VoiceLogController::class, 'store']);
    });
    Route::post('voice-logs/{voiceLog}/confirm', [VoiceLogController::class, 'confirm']);

    // Diary: one local day of confirmed entries. {date} = YYYY-MM-DD or "today".
    Route::get('days/{date}', [DayController::class, 'show']);

    // Reminders. The phone schedules local notifications from this list.
    Route::get('schedules', [ScheduleController::class, 'index']);
    Route::post('schedules', [ScheduleController::class, 'store']);
    Route::patch('schedules/{schedule}', [ScheduleController::class, 'update'])->whereNumber('schedule');
    Route::delete('schedules/{schedule}', [ScheduleController::class, 'destroy'])->whereNumber('schedule');

    // TODO next: health sync (HealthKit/Health Connect batches), dashboard, exercises.
});

/*
 * The `voice-log` limiter is registered in AppServiceProvider::boot():
 *
 * RateLimiter::for('voice-log', fn (Request $r) => [
 *     Limit::perMinute(10)->by($r->user()->id),
 *     Limit::perDay(150)->by($r->user()->id),
 * ]);
 */

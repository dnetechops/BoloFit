<?php

use App\Http\Controllers\Api\V1\AuthController;
use App\Http\Controllers\Api\V1\BodyMeasurementController;
use App\Http\Controllers\Api\V1\DashboardController;
use App\Http\Controllers\Api\V1\DayController;
use App\Http\Controllers\Api\V1\ExerciseController;
use App\Http\Controllers\Api\V1\FrequentMealController;
use App\Http\Controllers\Api\V1\HealthController;
use App\Http\Controllers\Api\V1\HealthProfileController;
use App\Http\Controllers\Api\V1\HealthSyncController;
use App\Http\Controllers\Api\V1\LabResultController;
use App\Http\Controllers\Api\V1\MealController;
use App\Http\Controllers\Api\V1\MeController;
use App\Http\Controllers\Api\V1\OwnFoodController;
use App\Http\Controllers\Api\V1\ScheduleController;
use App\Http\Controllers\Api\V1\SleepController;
use App\Http\Controllers\Api\V1\VitalController;
use App\Http\Controllers\Api\V1\VoiceLogController;
use App\Http\Controllers\Api\V1\WaterController;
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
    // Privacy rights: export everything, or delete the account (password again).
    Route::get('me/export', [MeController::class, 'export'])->middleware('throttle:export');
    Route::delete('me', [MeController::class, 'destroy'])->middleware('throttle:account-delete');

    // Voice/text logging. Throttled: every call costs Groq tokens.
    Route::middleware('throttle:voice-log')->group(function () {
        Route::post('voice-logs', [VoiceLogController::class, 'store']);
    });
    Route::post('voice-logs/{voiceLog}/confirm', [VoiceLogController::class, 'confirm']);
    // Usual meals (M19): one tap makes a draft from the user's own history. No Groq call.
    Route::get('meals/frequent', [FrequentMealController::class, 'index']);
    Route::post('meals/frequent/{key}/draft', [FrequentMealController::class, 'draft'])
        ->where('key', '[0-9a-f]{12}')->middleware('throttle:60,1');

    // My foods (M26): the user's own calories for foods we don't know. Used only for their own logs.
    Route::get('my-foods', [OwnFoodController::class, 'index']);
    Route::post('my-foods', [OwnFoodController::class, 'store'])->middleware('throttle:60,1');
    Route::delete('my-foods/{id}', [OwnFoodController::class, 'destroy'])->whereNumber('id');

    // Diary: one local day of confirmed entries. {date} = YYYY-MM-DD or "today".
    Route::get('days/{date}', [DayController::class, 'show']);
    // History: daily totals for the Monday-Sunday week holding {date} (YYYY-MM-DD or "today").
    Route::get('weeks/{date}', [DayController::class, 'week']);

    // Reminders. The phone schedules local notifications from this list.
    Route::get('schedules', [ScheduleController::class, 'index']);
    Route::post('schedules', [ScheduleController::class, 'store']);
    Route::patch('schedules/{schedule}', [ScheduleController::class, 'update'])->whereNumber('schedule');
    Route::delete('schedules/{schedule}', [ScheduleController::class, 'destroy'])->whereNumber('schedule');

    // Today screen in one call (steps, kcal, water, sleep, meals by slot, next reminder).
    Route::get('dashboard/today', [DashboardController::class, 'today']);

    // Read-only sync from HealthKit / Health Connect. Idempotent batches; throttled per user.
    Route::middleware('throttle:health-sync')->prefix('health-sync')->group(function () {
        Route::post('daily-metrics', [HealthSyncController::class, 'dailyMetrics']);
        Route::post('workouts', [HealthSyncController::class, 'workouts']);
        Route::post('sleep', [HealthSyncController::class, 'sleep']);
        Route::post('body', [HealthSyncController::class, 'body']);
        Route::post('vitals', [HealthSyncController::class, 'vitals']);
    });

    // Health profile (M10). Weight/waist history needs no extra consent; lab results need the
    // user's separate, explicit consent (403 health_consent_required). Withdrawing erases them.
    // Vitals (M21) have their own consent (?purpose=vitals), same rules.
    Route::get('biomarkers', [HealthProfileController::class, 'biomarkers']);
    Route::get('biomarkers/{marker}/foods', [HealthProfileController::class, 'foods']);
    Route::get('health-profile/consent', [HealthProfileController::class, 'consent']);
    Route::post('health-profile/consent', [HealthProfileController::class, 'grant']);
    Route::delete('health-profile/consent', [HealthProfileController::class, 'withdraw']);
    Route::get('vitals', [VitalController::class, 'index']);
    Route::get('lab-results', [LabResultController::class, 'index']);
    Route::post('lab-results', [LabResultController::class, 'store']);
    Route::patch('lab-results/{id}', [LabResultController::class, 'update'])->whereNumber('id');
    Route::delete('lab-results/{id}', [LabResultController::class, 'destroy'])->whereNumber('id');
    Route::get('body-measurements', [BodyMeasurementController::class, 'index']);
    Route::post('body-measurements', [BodyMeasurementController::class, 'store']);
    Route::delete('body-measurements/{id}', [BodyMeasurementController::class, 'destroy'])->whereNumber('id');

    // Fix or remove a saved entry. Synced workouts and sleep are read-only (409).
    foreach ([
        'meals' => MealController::class,
        'exercises' => ExerciseController::class,
        'water' => WaterController::class,
        'sleep' => SleepController::class,
    ] as $path => $controller) {
        Route::patch("{$path}/{id}", [$controller, 'update'])->whereNumber('id');
        Route::delete("{$path}/{id}", [$controller, 'destroy'])->whereNumber('id');
    }
});

/*
 * The `voice-log` limiter is registered in AppServiceProvider::boot():
 *
 * RateLimiter::for('voice-log', fn (Request $r) => [
 *     Limit::perMinute(10)->by($r->user()->id),
 *     Limit::perDay(150)->by($r->user()->id),
 * ]);
 */

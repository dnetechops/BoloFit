<?php

use App\Http\Controllers\Web\Admin\ApiConsoleController as AdminApi;
use App\Http\Controllers\Web\Admin\AuthController as AdminAuth;
use App\Http\Controllers\Web\Admin\DashboardController as AdminDashboard;
use App\Http\Controllers\Web\Admin\FoodController as AdminFoods;
use App\Http\Controllers\Web\Admin\MetricsController as AdminMetrics;
use App\Http\Controllers\Web\Admin\UserController as AdminUsers;
use App\Http\Controllers\Web\Admin\WaitlistController as AdminWaitlist;
use App\Http\Controllers\Web\WaitlistController;
use App\Http\Middleware\EnsureAdmin;
use Illuminate\Cookie\Middleware\AddQueuedCookiesToResponse;
use Illuminate\Cookie\Middleware\EncryptCookies;
use Illuminate\Foundation\Http\Middleware\PreventRequestForgery;
use Illuminate\Session\Middleware\StartSession;
use Illuminate\Support\Facades\Route;
use Illuminate\View\Middleware\ShareErrorsFromSession;

// Static marketing pages. No session or cookies, so they load even when the database is down.
// The waitlist POST has no CSRF token (no session to keep one in): it only adds an email, it is
// rate-limited and has a honeypot, and a forged submit can do nothing a direct one couldn't.
Route::withoutMiddleware([
    EncryptCookies::class,
    AddQueuedCookiesToResponse::class,
    StartSession::class,
    ShareErrorsFromSession::class,
    PreventRequestForgery::class,
])->group(function () {
    Route::view('/', 'site.home')->name('home');
    // The intro page was folded into the landing page.
    Route::permanentRedirect('/intro', '/#how')->name('intro');
    Route::view('/privacy', 'site.privacy')->name('privacy');
    Route::view('/terms', 'site.terms')->name('terms');
    // US state consumer health data laws (Washington MHMDA, Nevada SB 370) want a separate, linked policy.
    Route::view('/consumer-health-privacy', 'site.consumer-health')->name('consumer-health');
    Route::post('/waitlist', [WaitlistController::class, 'store'])->middleware('throttle:waitlist')->name('waitlist.store');
});

// Admin: a normal web session (cookies + CSRF), only for accounts on ADMIN_EMAILS. Shows counts and
// account details, never anyone's logs. /admin/api is Swagger UI over packages/contracts/openapi.yaml.
Route::prefix('admin')->name('admin.')->group(function () {
    Route::get('login', [AdminAuth::class, 'show'])->name('login');
    Route::post('login', [AdminAuth::class, 'login'])->middleware('throttle:login')->name('login.attempt');
    Route::post('logout', [AdminAuth::class, 'logout'])->name('logout');

    Route::middleware(EnsureAdmin::class)->group(function () {
        Route::get('/', AdminDashboard::class)->name('dashboard');
        Route::get('metrics', AdminMetrics::class)->name('metrics');
        Route::get('users', [AdminUsers::class, 'index'])->name('users');
        Route::get('waitlist', [AdminWaitlist::class, 'index'])->name('waitlist');
        Route::get('waitlist.csv', [AdminWaitlist::class, 'export'])->name('waitlist.export');
        Route::get('foods', [AdminFoods::class, 'index'])->name('foods');
        Route::post('foods', [AdminFoods::class, 'store'])->name('foods.store');
        Route::get('foods/{food}/edit', [AdminFoods::class, 'edit'])->name('foods.edit');
        Route::put('foods/{food}', [AdminFoods::class, 'update'])->name('foods.update');
        Route::post('foods/{food}/aliases', [AdminFoods::class, 'addAlias'])->name('foods.alias');
        Route::get('api', [AdminApi::class, 'show'])->name('api');
        Route::get('api/openapi.yaml', [AdminApi::class, 'spec'])->name('api.spec');
    });
});

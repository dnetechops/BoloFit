<?php

use App\Http\Controllers\Web\WaitlistController;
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
    Route::post('/waitlist', [WaitlistController::class, 'store'])->middleware('throttle:waitlist')->name('waitlist.store');
});

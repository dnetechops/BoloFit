<?php

use Illuminate\Cookie\Middleware\AddQueuedCookiesToResponse;
use Illuminate\Cookie\Middleware\EncryptCookies;
use Illuminate\Foundation\Http\Middleware\PreventRequestForgery;
use Illuminate\Session\Middleware\StartSession;
use Illuminate\Support\Facades\Route;
use Illuminate\View\Middleware\ShareErrorsFromSession;

// Static marketing pages. No session or cookies, so they load even when the database is down.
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
});

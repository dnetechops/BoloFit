<?php

namespace App\Providers;

use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        //
    }

    public function boot(): void
    {
        // Every voice/text log costs Groq tokens: 10/min and 150/day per user.
        RateLimiter::for('voice-log', function (Request $request) {
            $key = (string) ($request->user()?->id ?? $request->ip());

            return [
                Limit::perMinute(10)->by('voice-log:min:'.$key),
                Limit::perDay(150)->by('voice-log:day:'.$key),
            ];
        });
    }
}

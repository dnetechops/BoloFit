<?php

namespace App\Providers;

use App\Services\Costs\GroqUsageRecorder;
use App\Services\Groq\GroqClient;
use App\Services\Llm\LlmGateway;
use App\Services\Nutrition\PersonalFoodMatcher;
use App\Services\VoiceLog\FoodMatcher;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Client\Events\ResponseReceived;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        // M26: every FoodMatcher also knows the signed-in user's own calories (shared foods still win).
        $this->app->bind(FoodMatcher::class, PersonalFoodMatcher::class);
        // M34: Groq key pool + OpenAI backup, in place of the single-key client (GroqClient unchanged).
        $this->app->bind(GroqClient::class, LlmGateway::class);
    }

    public function boot(): void
    {
        // M33: token counts and audio seconds of every Groq call, for cost per log (no content).
        Event::listen(ResponseReceived::class, [GroqUsageRecorder::class, 'handle']);

        // Every voice/text log costs Groq tokens: 10/min and 150/day per user.
        RateLimiter::for('voice-log', function (Request $request) {
            $key = (string) ($request->user()?->id ?? $request->ip());

            return [
                Limit::perMinute(10)->by('voice-log:min:'.$key),
                Limit::perDay(150)->by('voice-log:day:'.$key),
            ];
        });

        // Login: 5/min per email+IP (brute force on one account) and 20/min per IP (spraying).
        RateLimiter::for('login', fn (Request $request) => [
            Limit::perMinute(5)->by('login:'.mb_strtolower((string) $request->input('email')).'|'.$request->ip()),
            Limit::perMinute(20)->by('login-ip:'.$request->ip()),
        ]);

        // Health sync: a few batches per app open; 60/min leaves room for a 7-day backfill.
        RateLimiter::for('health-sync', fn (Request $request) => Limit::perMinute(60)
            ->by('health-sync:'.($request->user()?->id ?? $request->ip())));

        RateLimiter::for('register', fn (Request $request) => Limit::perHour(10)->by('register:'.$request->ip()));

        // Account export (a full dump) and deletion (a password check): per user.
        RateLimiter::for('export', fn (Request $request) => Limit::perHour(10)->by('export:'.$request->user()?->id));
        RateLimiter::for('account-delete', fn (Request $request) => Limit::perMinute(5)->by('account-delete:'.$request->user()?->id));

        // Waitlist form on the landing page: 5/min and 30/day per IP.
        RateLimiter::for('waitlist', fn (Request $request) => [
            Limit::perMinute(5)->by('waitlist:min:'.$request->ip()),
            Limit::perDay(30)->by('waitlist:day:'.$request->ip()),
        ]);
    }
}

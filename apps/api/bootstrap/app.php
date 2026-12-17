<?php

use App\Services\Waitlist\WaitlistRedirect;
use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;
use Illuminate\Http\Exceptions\ThrottleRequestsException;
use Illuminate\Http\Request;
use Sentry\Laravel\Integration;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        api: __DIR__.'/../routes/api.php',
        commands: __DIR__.'/../routes/console.php',
        health: '/up',
    )
    ->withMiddleware(function (Middleware $middleware): void {
        //
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        // M36: errors to Sentry when SENTRY_DSN is set, scrubbed by App\Support\SentryScrubber.
        Integration::handles($exceptions);

        $exceptions->shouldRenderJsonWhen(
            fn (Request $request) => $request->is('api/*') || $request->expectsJson(),
        );

        // Waitlist form: too many submits from one IP go back to the page with a message, not a bare 429.
        $exceptions->render(fn (ThrottleRequestsException $e, Request $request) => $request->routeIs('waitlist.store')
            ? redirect()->to(WaitlistRedirect::to('busy', $request->input('source')))
            : null);
    })->create();

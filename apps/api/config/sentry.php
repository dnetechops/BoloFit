<?php

use App\Support\SentryScrubber;

/*
 * Crash and error reporting (M36). Off while SENTRY_DSN is empty.
 * Health app: reports carry the error TYPE and stack trace only. No messages (they can hold SQL
 * bindings or provider replies), no request data, no user, no logs, no breadcrumbs, no tracing.
 * These are fixed here on purpose, not .env switches: see SentryScrubber and the privacy policy.
 * In the Sentry project also turn on "Prevent Storing of IP Addresses" (docs/runbooks/sentry.md).
 */
return [
    'dsn' => env('SENTRY_DSN'),
    'release' => env('SENTRY_RELEASE'),
    'environment' => env('SENTRY_ENVIRONMENT', env('APP_ENV')),
    'sample_rate' => 1.0,

    'send_default_pii' => false,
    'traces_sample_rate' => null,
    'profiles_sample_rate' => null,
    'enable_logs' => false,
    'enable_metrics' => false,
    'data_collection' => [
        'user_info' => false,
        'cookies' => ['mode' => 'off'],
        'http_headers' => ['mode' => 'off'],
        'http_bodies' => [],
        'url_query_params' => ['mode' => 'off'],
        'gen_ai' => ['inputs' => false, 'outputs' => false],
        'database_query_data' => false,
        'queues' => false,
        'stack_frame_variables' => false,
        'frame_context_lines' => 5, // source code lines around a frame (our code, not user data)
    ],

    'before_send' => [SentryScrubber::class, 'beforeSend'],
    'before_breadcrumb' => [SentryScrubber::class, 'dropBreadcrumb'],

    'breadcrumbs' => [
        'logs' => false, 'cache' => false, 'livewire' => false, 'sql_queries' => false, 'sql_bindings' => false,
        'queue_info' => false, 'command_info' => false, 'http_client_requests' => false, 'notifications' => false,
    ],
    'tracing' => ['default_integrations' => false],
];

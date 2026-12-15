<?php

return [
    /*
    | Who can open /admin: a comma-separated list of account emails (they sign in with their normal
    | password). Empty = nobody. There is no admin flag in the database on purpose: access is a
    | deploy-time decision, visible in .env.
    */
    'emails' => array_values(array_filter(array_map(
        fn (string $e) => mb_strtolower(trim($e)),
        explode(',', (string) env('ADMIN_EMAILS', '')),
    ))),

    // The API contract shown on /admin/api (shared with the mobile app).
    'openapi_path' => env('ADMIN_OPENAPI_PATH', base_path('../../packages/contracts/openapi.yaml')),
];

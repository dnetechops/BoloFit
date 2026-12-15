<?php

namespace App\Http\Controllers\Web\Admin;

use App\Http\Controllers\Controller;
use Illuminate\Http\Response;
use Illuminate\View\View;

/** Swagger UI over the shared contract, pointed at this server. */
class ApiConsoleController extends Controller
{
    public function show(): View
    {
        return view('admin.api');
    }

    public function spec(): Response
    {
        $path = config('admin.openapi_path');
        abort_unless(is_string($path) && is_file($path), 404, 'openapi.yaml not found: set ADMIN_OPENAPI_PATH.');

        // Point "Try it out" at this server instead of the contract's localhost default.
        $yaml = preg_replace(
            '/^servers:\n(  - .*\n)+/m',
            "servers:\n  - url: ".url('/api/v1')."\n",
            file_get_contents($path),
            1,
        );

        return response($yaml, 200, ['Content-Type' => 'application/yaml; charset=UTF-8']);
    }
}

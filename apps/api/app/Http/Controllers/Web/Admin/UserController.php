<?php

namespace App\Http\Controllers\Web\Admin;

use App\Http\Controllers\Controller;
use App\Services\Admin\AdminStats;
use Illuminate\Http\Request;
use Illuminate\View\View;

class UserController extends Controller
{
    public function index(Request $request, AdminStats $stats): View
    {
        $q = trim((string) $request->query('q')) ?: null;

        return view('admin.users', ['users' => $stats->users($q), 'q' => $q]);
    }
}

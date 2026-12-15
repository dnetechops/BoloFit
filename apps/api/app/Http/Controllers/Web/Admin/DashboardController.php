<?php

namespace App\Http\Controllers\Web\Admin;

use App\Http\Controllers\Controller;
use App\Services\Admin\AdminStats;
use Illuminate\View\View;

class DashboardController extends Controller
{
    public function __invoke(AdminStats $stats): View
    {
        return view('admin.dashboard', ['s' => $stats->overview(), 'unmatched' => $stats->unmatchedFoods()]);
    }
}

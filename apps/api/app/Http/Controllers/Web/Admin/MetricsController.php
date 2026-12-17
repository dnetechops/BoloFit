<?php

namespace App\Http\Controllers\Web\Admin;

use App\Http\Controllers\Controller;
use App\Services\Admin\BetaMetrics;
use Illuminate\View\View;

/** /admin/metrics: the PRFAQ's v1 success metrics (M28). Counts only. */
class MetricsController extends Controller
{
    public function __invoke(BetaMetrics $m): View
    {
        return view('admin.metrics', [
            'retention' => $m->retention(),
            'mix' => $m->logMix(),
            'parser' => $m->parser(),
            'foods' => $m->foods(),
            'weekly' => $m->weekly(),
        ]);
    }
}

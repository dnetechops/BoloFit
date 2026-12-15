<?php

namespace App\Http\Controllers\Web\Admin;

use App\Http\Controllers\Controller;
use App\Services\Admin\AdminStats;
use App\Services\Waitlist\WaitlistService;
use Illuminate\Http\Request;
use Illuminate\View\View;
use Symfony\Component\HttpFoundation\StreamedResponse;

class WaitlistController extends Controller
{
    public function index(Request $request, AdminStats $stats): View
    {
        $platform = $this->platform($request);

        return view('admin.waitlist', ['signups' => $stats->waitlist($platform), 'platform' => $platform]);
    }

    /** The same CSV as `php artisan waitlist:export`. */
    public function export(Request $request, WaitlistService $waitlist): StreamedResponse
    {
        $platform = $this->platform($request);

        return response()->streamDownload(function () use ($waitlist, $platform) {
            $out = fopen('php://output', 'w');
            $waitlist->writeCsv($out, $platform);
            fclose($out);
        }, 'waitlist-'.now()->format('Y-m-d').'.csv', ['Content-Type' => 'text/csv; charset=UTF-8']);
    }

    private function platform(Request $request): ?string
    {
        $p = $request->query('platform');

        return in_array($p, ['iphone', 'android'], true) ? $p : null;
    }
}

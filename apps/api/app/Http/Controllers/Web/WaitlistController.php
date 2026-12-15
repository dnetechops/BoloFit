<?php

namespace App\Http\Controllers\Web;

use App\Http\Controllers\Controller;
use App\Http\Requests\Web\JoinWaitlistRequest;
use App\Services\Waitlist\WaitlistRedirect;
use App\Services\Waitlist\WaitlistService;
use Illuminate\Http\RedirectResponse;

class WaitlistController extends Controller
{
    public function store(JoinWaitlistRequest $request, WaitlistService $waitlist): RedirectResponse
    {
        $data = $request->validated();

        // Bots get the same answer as people, and nothing is stored.
        if (! $request->isBot()) {
            $waitlist->join($data['email'], $data['platform'], $data['source'] ?? null);
        }

        return redirect()->to(WaitlistRedirect::to('joined', $data['source'] ?? null));
    }
}

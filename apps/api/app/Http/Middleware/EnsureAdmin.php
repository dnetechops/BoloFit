<?php

namespace App\Http\Middleware;

use App\Services\Admin\AdminAccess;
use Closure;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Symfony\Component\HttpFoundation\Response;

/** /admin pages: a signed-in web session whose account is on the ADMIN_EMAILS list. */
class EnsureAdmin
{
    public function __construct(private AdminAccess $access) {}

    public function handle(Request $request, Closure $next): Response
    {
        $user = Auth::guard('web')->user();
        if ($user === null) {
            return redirect()->guest(route('admin.login'));
        }
        if (! $this->access->isAdmin($user)) {
            // Removed from the list since signing in: end the session.
            Auth::guard('web')->logout();
            $request->session()->invalidate();

            return redirect()->route('admin.login')->withErrors(['email' => 'This account is not an admin.']);
        }

        $response = $next($request);
        // Admin pages hold user data: never cache them, never let other sites frame them.
        $response->headers->set('Cache-Control', 'no-store, private');
        $response->headers->set('X-Frame-Options', 'DENY');
        $response->headers->set('X-Robots-Tag', 'noindex, nofollow');

        return $response;
    }
}

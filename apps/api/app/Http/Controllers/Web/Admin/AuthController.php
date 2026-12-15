<?php

namespace App\Http\Controllers\Web\Admin;

use App\Http\Controllers\Controller;
use App\Http\Requests\Web\Admin\AdminLoginRequest;
use App\Services\Admin\AdminAccess;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\View\View;

class AuthController extends Controller
{
    public function show(): View|RedirectResponse
    {
        return Auth::guard('web')->check() ? redirect()->route('admin.dashboard') : view('admin.login');
    }

    public function login(AdminLoginRequest $request, AdminAccess $access): RedirectResponse
    {
        $guard = Auth::guard('web');
        // Same answer for "no account", "wrong password" and "not an admin": don't confirm who has access.
        $fail = fn () => back()->onlyInput('email')->withErrors(['email' => 'Those details don\'t match an admin account.']);

        if (! $guard->attempt($request->validated())) {
            return $fail();
        }
        if (! $access->isAdmin($guard->user())) {
            $guard->logout();

            return $fail();
        }
        $request->session()->regenerate();

        return redirect()->intended(route('admin.dashboard'));
    }

    public function logout(Request $request): RedirectResponse
    {
        Auth::guard('web')->logout();
        $request->session()->invalidate();
        $request->session()->regenerateToken();

        return redirect()->route('admin.login');
    }
}

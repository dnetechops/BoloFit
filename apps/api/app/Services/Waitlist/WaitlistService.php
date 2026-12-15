<?php

namespace App\Services\Waitlist;

use App\Models\WaitlistSignup;

class WaitlistService
{
    public const PLATFORMS = ['iphone', 'android', 'both'];

    public const SOURCES = ['hero', 'cta'];

    /**
     * Add an email to the waitlist. Idempotent: signing up again only updates the platform,
     * and the caller can't tell a new email from a known one (no list probing).
     */
    public function join(string $email, string $platform, ?string $source): WaitlistSignup
    {
        $signup = WaitlistSignup::firstOrNew(['email' => mb_strtolower(trim($email))]);
        $signup->platform = $platform;
        $signup->source ??= $source;
        $signup->consented_at ??= now();
        $signup->save();

        return $signup;
    }
}

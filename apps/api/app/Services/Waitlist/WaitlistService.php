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

    /**
     * CSV of signups (email, platform, source, signed_up_at), oldest first. A platform filter keeps "both".
     *
     * @param  resource  $out
     * @return int rows written
     */
    public function writeCsv($out, ?string $platform = null): int
    {
        fputcsv($out, ['email', 'platform', 'source', 'signed_up_at'], escape: '');
        $count = 0;
        WaitlistSignup::query()
            ->when($platform, fn ($q, $p) => $q->whereIn('platform', [$p, 'both']))
            ->orderBy('id')
            ->each(function (WaitlistSignup $s) use ($out, &$count) {
                fputcsv($out, [$s->email, $s->platform, $s->source, $s->created_at?->toIso8601String()], escape: '');
                $count++;
            });

        return $count;
    }
}

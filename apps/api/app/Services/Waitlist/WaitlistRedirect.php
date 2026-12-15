<?php

namespace App\Services\Waitlist;

/** The landing-page URL a waitlist submit returns to: /?waitlist=<status>#<the form they used>. */
final class WaitlistRedirect
{
    /** @param 'joined'|'invalid'|'busy' $status */
    public static function to(string $status, mixed $source): string
    {
        return route('home', ['waitlist' => $status]).'#'.($source === 'hero' ? 'join' : 'download');
    }
}

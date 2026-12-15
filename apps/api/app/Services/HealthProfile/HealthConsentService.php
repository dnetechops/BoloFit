<?php

namespace App\Services\HealthProfile;

use App\Exceptions\HealthConsentRequired;
use App\Models\HealthConsent;
use App\Models\LabResult;
use App\Models\User;
use Illuminate\Support\Facades\DB;

/**
 * Separate, explicit, revocable consent for lab results (sensitive health data):
 * DPDP Act s.6 (India), PIPEDA express consent + Quebec Law 25 (Canada), and the
 * Washington My Health My Data Act / FTC Health Breach Notification Rule (USA).
 * Withdrawing is as easy as granting, and erases the data it covered.
 */
class HealthConsentService
{
    public const PURPOSE = 'lab_results';

    public function active(User $user): ?HealthConsent
    {
        return HealthConsent::where('user_id', $user->id)->where('purpose', self::PURPOSE)
            ->whereNull('withdrawn_at')->latest('granted_at')->latest('id')->first();
    }

    public function ensure(User $user): void
    {
        if ($this->active($user) === null) {
            throw new HealthConsentRequired;
        }
    }

    /** Idempotent: an existing active consent is returned as is. */
    public function grant(User $user): HealthConsent
    {
        return $this->active($user) ?? HealthConsent::create([
            'user_id' => $user->id,
            'purpose' => self::PURPOSE,
            'policy_version' => (string) config('health.consent_version'),
            'granted_at' => now(),
        ]);
    }

    /** Stops processing and erases every lab result. The consent row stays, marked withdrawn, as proof. */
    public function withdraw(User $user): int
    {
        return DB::transaction(function () use ($user) {
            HealthConsent::where('user_id', $user->id)->where('purpose', self::PURPOSE)
                ->whereNull('withdrawn_at')->update(['withdrawn_at' => now()]);

            return LabResult::where('user_id', $user->id)->delete();
        });
    }
}

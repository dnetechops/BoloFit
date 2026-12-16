<?php

namespace App\Services\HealthProfile;

use App\Exceptions\HealthConsentRequired;
use App\Models\HealthConsent;
use App\Models\LabResult;
use App\Models\User;
use App\Models\VitalReading;
use Illuminate\Support\Facades\DB;

/**
 * Separate, explicit, revocable consent per purpose: lab results, and vitals read from
 * Apple Health / Health Connect (sensitive health data):
 * DPDP Act s.6 (India), PIPEDA express consent + Quebec Law 25 (Canada), and the
 * Washington My Health My Data Act / FTC Health Breach Notification Rule (USA).
 * Withdrawing is as easy as granting, and erases the data it covered.
 */
class HealthConsentService
{
    public const PURPOSE = 'lab_results';

    public const VITALS = 'vitals';

    public const PURPOSES = [self::PURPOSE, self::VITALS];

    public function active(User $user, string $purpose = self::PURPOSE): ?HealthConsent
    {
        return HealthConsent::where('user_id', $user->id)->where('purpose', $purpose)
            ->whereNull('withdrawn_at')->latest('granted_at')->latest('id')->first();
    }

    public function ensure(User $user, string $purpose = self::PURPOSE): void
    {
        if ($this->active($user, $purpose) === null) {
            throw new HealthConsentRequired;
        }
    }

    /** Idempotent: an existing active consent is returned as is. */
    public function grant(User $user, string $purpose = self::PURPOSE): HealthConsent
    {
        return $this->active($user, $purpose) ?? HealthConsent::create([
            'user_id' => $user->id,
            'purpose' => $purpose,
            'policy_version' => (string) config('health.consent_version'),
            'granted_at' => now(),
        ]);
    }

    /**
     * Stops processing and erases everything the purpose covered (lab results, or vitals).
     * The consent row stays, marked withdrawn, as proof.
     */
    public function withdraw(User $user, string $purpose = self::PURPOSE): int
    {
        return DB::transaction(function () use ($user, $purpose) {
            HealthConsent::where('user_id', $user->id)->where('purpose', $purpose)
                ->whereNull('withdrawn_at')->update(['withdrawn_at' => now()]);

            return ($purpose === self::VITALS ? VitalReading::query() : LabResult::query())
                ->where('user_id', $user->id)->delete();
        });
    }
}

<?php

namespace App\Services\Profile;

use App\Models\User;
use App\Services\HealthProfile\BodyMeasurementService;

class ProfileService
{
    public function __construct(private BodyMeasurementService $measurements) {}

    /** @param  array<string, mixed>  $data  validated subset of the profile fields */
    public function update(User $user, array $data): User
    {
        $user->fill($data)->save();

        // A new weight in the profile (onboarding, edit) also becomes today's point in the weight history.
        if (isset($data['weight_kg']) && $user->wasChanged('weight_kg')) {
            $this->measurements->record($user, 'weight', (float) $data['weight_kg']);
        }

        return $user->refresh();
    }
}

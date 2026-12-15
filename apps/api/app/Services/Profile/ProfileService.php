<?php

namespace App\Services\Profile;

use App\Models\User;

class ProfileService
{
    /** @param  array<string, mixed>  $data  validated subset of the profile fields */
    public function update(User $user, array $data): User
    {
        $user->fill($data)->save();

        return $user->refresh();
    }
}

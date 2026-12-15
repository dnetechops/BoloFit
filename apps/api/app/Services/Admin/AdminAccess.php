<?php

namespace App\Services\Admin;

use App\Models\User;

/** Admins are the accounts listed in config('admin.emails'). */
class AdminAccess
{
    public function isAdmin(?User $user): bool
    {
        return $user !== null && in_array(mb_strtolower($user->email), config('admin.emails'), true);
    }
}

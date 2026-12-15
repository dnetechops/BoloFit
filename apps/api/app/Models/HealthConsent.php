<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

/** A record of explicit consent for one purpose. Kept on withdrawal as proof (withdrawn_at set). */
class HealthConsent extends Model
{
    protected $guarded = ['id'];

    protected function casts(): array
    {
        return ['granted_at' => 'datetime', 'withdrawn_at' => 'datetime'];
    }
}

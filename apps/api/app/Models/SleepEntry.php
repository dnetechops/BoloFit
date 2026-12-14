<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class SleepEntry extends Model
{
    protected $guarded = ['id'];

    protected function casts(): array
    {
        return ['logged_at' => 'datetime'];
    }
}

<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class WaterEntry extends Model
{
    protected $guarded = ['id'];

    protected function casts(): array
    {
        return ['logged_at' => 'datetime'];
    }
}

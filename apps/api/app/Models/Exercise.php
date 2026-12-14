<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Exercise extends Model
{
    protected $guarded = ['id'];

    protected function casts(): array
    {
        return ['aliases' => 'array', 'primary_muscles' => 'array', 'secondary_muscles' => 'array', 'instructions' => 'array', 'images' => 'array'];
    }
}

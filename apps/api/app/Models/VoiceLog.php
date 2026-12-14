<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class VoiceLog extends Model
{
    protected $guarded = ['id'];

    protected function casts(): array
    {
        return ['parsed' => 'array', 'confirmed' => 'array'];
    }
}

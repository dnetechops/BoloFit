<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

/** One vital sign reading from Health sync. Needs active `vitals` consent. */
class VitalReading extends Model
{
    protected $guarded = ['id'];

    protected function casts(): array
    {
        return ['measured_at' => 'datetime', 'value' => 'float', 'value2' => 'float'];
    }
}

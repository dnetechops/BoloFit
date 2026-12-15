<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

/** One body measurement per kind per local day (weight in kg, waist in cm). */
class BodyMeasurement extends Model
{
    protected $guarded = ['id'];

    protected function casts(): array
    {
        return ['measured_on' => 'date', 'value' => 'float'];
    }
}

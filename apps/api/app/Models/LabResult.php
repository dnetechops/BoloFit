<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

/** One lab test value, as printed on the user's report. Needs active `lab_results` consent. */
class LabResult extends Model
{
    protected $guarded = ['id'];

    protected function casts(): array
    {
        return [
            'taken_on' => 'date',
            'value' => 'float',
            'value_std' => 'float',
            'ref_low' => 'float',
            'ref_high' => 'float',
            'note' => 'encrypted',
        ];
    }
}

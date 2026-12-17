<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

/** Calories one user typed for a food the shared table lacks (M26). Never shared with other users. */
class OwnFood extends Model
{
    protected $table = 'own_foods'; // "food" is uncountable: name the table

    protected $guarded = ['id'];

    protected function casts(): array
    {
        return ['kcal' => 'float'];
    }
}

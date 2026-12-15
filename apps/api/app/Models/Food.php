<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Food extends Model
{
    // Laravel treats "food" as uncountable and would look for a `food` table.
    protected $table = 'foods';

    protected $guarded = ['id'];

    protected function casts(): array
    {
        return ['aliases' => 'array', 'kcal_per_100' => 'float', 'kcal_per_serving' => 'float'];
    }
}

<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class MealEntry extends Model
{
    protected $guarded = ['id'];

    protected function casts(): array
    {
        return ['logged_at' => 'datetime', 'kcal_incomplete' => 'boolean'];
    }

    public function items(): HasMany
    {
        return $this->hasMany(MealItem::class);
    }
}

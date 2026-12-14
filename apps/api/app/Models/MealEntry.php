<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class MealEntry extends Model
{
    protected $guarded = ['id'];

    protected function casts(): array
    {
        return ['logged_at' => 'datetime', 'kcal_incomplete' => 'boolean'];
    }

    public function items(): \Illuminate\Database\Eloquent\Relations\HasMany
    {
        return $this->hasMany(MealItem::class);
    }
}

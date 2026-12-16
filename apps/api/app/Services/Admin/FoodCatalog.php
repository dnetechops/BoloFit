<?php

namespace App\Services\Admin;

use App\Models\Food;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;

/** Admin edits to the foods table that FoodMatcher reads. Names and aliases are stored lowercase. */
class FoodCatalog
{
    public function search(?string $q): LengthAwarePaginator
    {
        return Food::query()
            ->when($q, fn ($query, $s) => $query->where('name', 'like', '%'.addcslashes(mb_strtolower($s), '%_').'%'))
            ->orderBy('name')->paginate(50)->withQueryString();
    }

    public function create(array $data): Food
    {
        return Food::create($this->attributes($data) + ['source' => 'manual']);
    }

    public function update(Food $food, array $data): Food
    {
        $food->update($this->attributes($data));

        return $food;
    }

    /** Teach FoodMatcher a name people use for this food (from the unmatched list). */
    public function addAlias(Food $food, string $alias): Food
    {
        $food->update(['aliases' => array_values(array_unique([...($food->aliases ?? []), mb_strtolower(trim($alias))]))]);

        return $food;
    }

    /** "chapati, Phulka" -> ["chapati", "phulka"] */
    public static function aliases(?string $csv): array
    {
        return array_values(array_unique(array_filter(array_map(
            fn (string $a) => mb_strtolower(trim($a)),
            explode(',', (string) $csv),
        ))));
    }

    private function attributes(array $data): array
    {
        return [
            'name' => mb_strtolower(trim($data['name'])),
            'aliases' => self::aliases($data['aliases'] ?? null),
            'kcal_per_serving' => $data['kcal_per_serving'] ?? null,
            'serving_unit' => isset($data['serving_unit']) ? mb_strtolower(trim($data['serving_unit'])) : null,
            'kcal_per_100' => $data['kcal_per_100'] ?? null,
        ];
    }
}

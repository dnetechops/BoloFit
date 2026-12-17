<?php

namespace App\Services\Nutrition;

use App\Models\MealEntry;
use App\Models\MealItem;
use App\Models\OwnFood;
use App\Models\User;
use App\Services\VoiceLog\FoodSearch;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;

/**
 * "Add calories for this food" (M26). The user types the calories for one unit of a food we don't
 * know; from then on their own logs of that food (same unit) count it. The shared foods table always
 * wins when it has a value. Nobody else ever sees or uses these numbers.
 *
 * - Units: '' = one serving. For g / ml the number is per 100, like the shared table.
 * - Saving also fills the user's saved meals where this food (same unit) had no calories. Known
 *   calories are never changed; deleting one keeps the meals as they are.
 */
class OwnFoods
{
    public const PER_100 = ['g', 'ml'];

    /** @return Collection<int, OwnFood> */
    public function forUser(User $user): Collection
    {
        return OwnFood::where('user_id', $user->id)->orderBy('name')->orderBy('unit')->get();
    }

    /** @return array{food: OwnFood, created: bool, meals_updated: int} */
    public function save(User $user, string $name, ?string $unit, float $kcal): array
    {
        $name = self::name($name);
        $unit = self::unit($unit);

        return DB::transaction(function () use ($user, $name, $unit, $kcal) {
            $food = OwnFood::updateOrCreate(
                ['user_id' => $user->id, 'name_key' => FoodSearch::key($name), 'unit' => $unit],
                ['name' => $name, 'kcal' => round($kcal, 1)],
            );

            return ['food' => $food, 'created' => $food->wasRecentlyCreated, 'meals_updated' => $this->fillMeals($user, $food)];
        });
    }

    public function delete(User $user, int $id): void
    {
        OwnFood::where('user_id', $user->id)->findOrFail($id)->delete();
    }

    /** The user's value for this food and unit, or null. */
    public function find(int $userId, string $name, ?string $unit): ?OwnFood
    {
        $key = FoodSearch::key($name);
        if ($key === '') {
            return null;
        }

        return OwnFood::where('user_id', $userId)->where('name_key', $key)->where('unit', self::unit($unit))->first();
    }

    public static function kcal(OwnFood $food, ?float $qty): float
    {
        $qty ??= 1;

        return round(in_array($food->unit, self::PER_100, true) ? $food->kcal * $qty / 100 : $food->kcal * $qty, 1);
    }

    public static function name(string $name): string
    {
        return mb_strtolower(trim(preg_replace('/\s+/u', ' ', $name)));
    }

    public static function unit(?string $unit): string
    {
        return mb_strtolower(trim((string) $unit));
    }

    /** Fill unknown calories of this food in the user's saved meals; returns how many meals changed. */
    private function fillMeals(User $user, OwnFood $food): int
    {
        $items = MealItem::query()
            ->join('meal_entries', 'meal_entries.id', '=', 'meal_items.meal_entry_id')
            ->where('meal_entries.user_id', $user->id)
            ->whereNull('meal_items.kcal')
            ->select('meal_items.*')
            ->get()
            ->filter(fn (MealItem $i) => FoodSearch::key($i->name) === $food->name_key && self::unit($i->unit) === $food->unit);

        foreach ($items as $item) {
            $item->update(['kcal' => self::kcal($food, $item->qty === null ? null : (float) $item->qty)]);
        }

        $meals = MealEntry::with('items')->whereIn('id', $items->pluck('meal_entry_id')->unique())->get();
        foreach ($meals as $meal) {
            $meal->update([
                'kcal_total' => round($meal->items->sum(fn ($i) => (float) ($i->kcal ?? 0))),
                'kcal_incomplete' => $meal->items->contains(fn ($i) => $i->kcal === null),
            ]);
        }

        return $meals->count();
    }
}

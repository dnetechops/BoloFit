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
 * - Units: '' = one serving. For g / ml the number is per 100, like the shared table. Units are
 *   canonical (Portions): "katoris" = katori, and a number given for 1 kg is stored per 100 g.
 * - A number for one sized unit also counts for the others (katori -> bowl, 100 g -> katori).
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
        [$canon, $times] = Portions::canonical($unit);
        $unit = $canon ?? '';
        $kcal /= $times; // "half plate = 200" is 400 per plate; "1 kg = 3500" is 350 per 100 g (below)
        if (in_array($unit, self::PER_100, true) && $times !== 1.0) {
            $kcal *= 100;
        }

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

    /** Calories from the user's own numbers for $qty $unit of this food, or null. */
    public function match(int $userId, string $name, ?float $qty, ?string $unit): ?float
    {
        $key = FoodSearch::key($name);

        return $key === '' ? null
            : self::kcalFrom(OwnFood::where('user_id', $userId)->where('name_key', $key)->get(), $qty, $unit);
    }

    /**
     * Same unit first; else any number for a sized unit, by grams (katori from bowl, 100 g from katori).
     *
     * @param  Collection<int, OwnFood>  $rows  one food's rows
     */
    public static function kcalFrom(Collection $rows, ?float $qty, ?string $unit): ?float
    {
        [$u, $times] = Portions::canonical($unit);
        $q = ($qty ?? 1) * $times;
        $same = $rows->firstWhere('unit', $u ?? '');
        if ($same) {
            return round(in_array($same->unit, self::PER_100, true) ? $same->kcal * $q / 100 : $same->kcal * $q, 1);
        }

        $grams = Portions::grams($qty, $unit);
        if ($grams === null) {
            return null;
        }
        foreach ($rows as $row) {
            if (in_array($row->unit, self::PER_100, true)) {
                return round($row->kcal * $grams / 100, 1);
            }
            if (isset(Portions::SIZES[$row->unit])) {
                return round($row->kcal * $grams / Portions::SIZES[$row->unit], 1);
            }
        }

        return null;
    }

    public static function name(string $name): string
    {
        return mb_strtolower(trim(preg_replace('/\s+/u', ' ', $name)));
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
            ->filter(fn (MealItem $i) => FoodSearch::key($i->name) === $food->name_key);
        $rows = OwnFood::where('user_id', $user->id)->where('name_key', $food->name_key)->get();

        $items = $items->filter(function (MealItem $item) use ($rows) {
            $kcal = self::kcalFrom($rows, $item->qty === null ? null : (float) $item->qty, $item->unit);
            if ($kcal === null) {
                return false;
            }
            $item->update(['kcal' => $kcal]);

            return true;
        });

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

<?php

namespace App\Services\Diary;

use App\Exceptions\SyncedEntryReadOnly;
use App\Models\ExerciseEntry;
use App\Models\MealEntry;
use App\Models\SleepEntry;
use App\Models\User;
use App\Models\WaterEntry;
use App\Services\VoiceLog\FoodMatcher;
use Carbon\CarbonImmutable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\DB;

/**
 * Edit or delete a saved entry. Callers pass entries already scoped to the user.
 *
 * - logged_at arrives as ISO 8601; without an offset it is read in the user's timezone. Stored in UTC.
 * - Meal calories are recomputed from the food DB, exactly like a confirmed draft. Client kcal is never trusted.
 * - Synced workouts and sleep (source other than manual/voice) are read-only.
 */
class EntryEditor
{
    /** Sources a user created in this app (everything else came from a health app). */
    public const OWN_SOURCES = ['manual', 'voice'];

    public function __construct(private FoodMatcher $foods) {}

    public function updateMeal(User $user, MealEntry $meal, array $data): MealEntry
    {
        return DB::transaction(function () use ($user, $meal, $data) {
            $meal->fill($this->times($user, $data, ['meal_slot']));

            if (array_key_exists('items', $data)) {
                $meal->items()->delete();
                $total = 0.0;
                $incomplete = false;
                foreach ($data['items'] as $item) {
                    $name = mb_strtolower(trim($item['name']));
                    $qty = isset($item['qty']) ? (float) $item['qty'] : null;
                    $unit = isset($item['unit']) && trim($item['unit']) !== '' ? mb_strtolower(trim($item['unit'])) : null;
                    $match = $this->foods->match($name, $qty, $unit);
                    $meal->items()->create([
                        'food_id' => $match['food_id'], 'name' => $name, 'qty' => $qty, 'unit' => $unit, 'kcal' => $match['kcal'],
                    ]);
                    $match['kcal'] === null ? $incomplete = true : $total += $match['kcal'];
                }
                $meal->kcal_total = round($total);
                $meal->kcal_incomplete = $incomplete;
            }

            $meal->save();

            return $meal->load('items');
        });
    }

    public function updateExercise(User $user, ExerciseEntry $exercise, array $data): ExerciseEntry
    {
        $this->assertOwn($exercise);
        $exercise->fill($this->times($user, $data, ['name', 'duration_min', 'distance_km', 'sets', 'reps', 'weight_kg']))->save();

        return $exercise;
    }

    public function updateWater(User $user, WaterEntry $water, array $data): WaterEntry
    {
        $water->fill($this->times($user, $data, ['ml']))->save();

        return $water;
    }

    public function updateSleep(User $user, SleepEntry $sleep, array $data): SleepEntry
    {
        $this->assertOwn($sleep);
        $sleep->fill($this->times($user, $data, ['hours']))->save();

        return $sleep;
    }

    public function delete(Model $entry): void
    {
        if ($entry instanceof ExerciseEntry || $entry instanceof SleepEntry) {
            $this->assertOwn($entry);
        }

        DB::transaction(function () use ($entry) {
            if ($entry instanceof MealEntry) {
                $entry->items()->delete();
            }
            $entry->delete();
        });
    }

    private function assertOwn(ExerciseEntry|SleepEntry $entry): void
    {
        if (! in_array($entry->source, self::OWN_SOURCES, true)) {
            throw new SyncedEntryReadOnly;
        }
    }

    /** The given keys that are present, plus logged_at converted to UTC. */
    private function times(User $user, array $data, array $keys): array
    {
        $out = array_intersect_key($data, array_flip($keys));
        if (isset($data['logged_at'])) {
            $out['logged_at'] = CarbonImmutable::parse($data['logged_at'], $user->timezone ?: 'UTC')->utc();
        }
        if (isset($out['name'])) {
            $out['name'] = trim($out['name']);
        }

        return $out;
    }
}

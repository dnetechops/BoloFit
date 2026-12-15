<?php

namespace App\Services\VoiceLog;

use Carbon\CarbonImmutable;

/**
 * Prepares a user-edited draft for VoiceLogCommitter.
 *
 * - Calories are recomputed from the food DB (FoodMatcher). Client kcal values are never trusted,
 *   and items the user added or renamed get matched the same way the parser does.
 * - logged_at is a LOCAL time in the log's timezone (that is what the parser emits);
 *   it is converted to UTC here so the DB holds one zone.
 * - Optional keys the committer reads directly are filled with null.
 */
class DraftReconciler
{
    public function __construct(private FoodMatcher $foods) {}

    public function reconcile(array $draft, string $timezone): array
    {
        $draft['entries'] = array_map(fn (array $e) => $this->entry($e, $timezone), $draft['entries'] ?? []);
        $draft['schedule_changes'] = array_map(fn (array $c) => $c + ['time' => null, 'days' => []], $draft['schedule_changes'] ?? []);
        $draft['unclear'] = [];

        return $draft;
    }

    private function entry(array $e, string $timezone): array
    {
        $e['logged_at'] = isset($e['logged_at'])
            ? CarbonImmutable::parse($e['logged_at'], $timezone)->utc()->toIso8601String()
            : null;

        if ($e['type'] === 'water') {
            $e['water_ml'] = (int) round($e['water_ml']);
        }

        if ($e['type'] !== 'meal') {
            return $e;
        }

        $total = 0.0;
        $incomplete = false;
        foreach ($e['food_items'] as &$item) {
            $item['name'] = mb_strtolower(trim($item['name']));
            $item['qty'] = isset($item['qty']) ? (float) $item['qty'] : null;
            $item['unit'] = isset($item['unit']) ? mb_strtolower(trim($item['unit'])) : null;

            $match = $this->foods->match($item['name'], $item['qty'], $item['unit']);
            $item['food_id'] = $match['food_id'];
            $item['kcal'] = $match['kcal'];
            $item['kcal_source'] = $match['source'];

            if ($match['kcal'] === null) {
                $incomplete = true;
            } else {
                $total += $match['kcal'];
            }
        }
        unset($item);

        $e['kcal_total'] = round($total);
        $e['kcal_incomplete'] = $incomplete;

        return $e;
    }
}

<?php

namespace App\Services\Diary;

use Illuminate\Support\Collection;

/**
 * Finds workouts the user logged by voice (or typed) that their phone also synced, so the
 * same run isn't counted twice. Pure: nothing is deleted or changed. A logged entry matches a
 * synced one when both are the same kind of activity, the logged time falls within an hour
 * of the synced workout (before its start or after its end), and, when both have a duration,
 * the durations are within 2x of each other. Each synced workout absorbs at most one entry;
 * ties go to the closest start. The synced entry wins: it is what the device measured.
 */
class WorkoutMatcher
{
    public const WINDOW_MIN = 60;

    /** Keyword => family. Order matters: the first hit wins ("walk run" counts as run). */
    private const FAMILIES = [
        'run' => 'run', 'jog' => 'run', 'sprint' => 'run',
        'walk' => 'walk', 'hike' => 'walk', 'hiking' => 'walk', 'stroll' => 'walk',
        'cycl' => 'cycle', 'bik' => 'cycle', 'spin' => 'cycle',
        'swim' => 'swim',
        'yoga' => 'yoga',
        'pilates' => 'pilates',
        'hiit' => 'hiit', 'high intensity' => 'hiit', 'interval' => 'hiit', 'crossfit' => 'hiit',
        'strength' => 'strength', 'weight' => 'strength', 'lift' => 'strength', 'gym' => 'strength',
        'elliptical' => 'elliptical', 'rowing' => 'rowing', 'rower' => 'rowing',
        'dance' => 'dance', 'danc' => 'dance', 'zumba' => 'dance',
        'badminton' => 'badminton', 'tennis' => 'tennis', 'cricket' => 'cricket',
        'football' => 'football', 'soccer' => 'football', 'basketball' => 'basketball',
    ];

    public static function family(string $name): ?string
    {
        $n = strtolower(trim($name));
        foreach (self::FAMILIES as $key => $family) {
            if (str_contains($n, $key)) {
                return $family;
            }
        }

        // Unknown activity: only an identical name counts as the same kind.
        return $n === '' ? null : 'name:'.$n;
    }

    public static function synced(object $e): bool
    {
        return in_array($e->source, ['healthkit', 'health_connect'], true);
    }

    /**
     * @param  Collection<int, object>  $entries  exercise entries (any order)
     * @return array<int, int> logged entry id => synced entry id it duplicates
     */
    public static function matches(Collection $entries): array
    {
        $synced = $entries->filter(fn ($e) => self::synced($e))->values();
        if ($synced->isEmpty()) {
            return [];
        }
        $taken = [];
        $out = [];
        $logged = $entries->reject(fn ($e) => self::synced($e))->sortBy(fn ($e) => $e->logged_at->getTimestamp());

        foreach ($logged as $e) {
            $family = self::family($e->name);
            $at = $e->logged_at->getTimestamp();
            $best = null;
            $bestGap = PHP_INT_MAX;
            foreach ($synced as $s) {
                if (isset($taken[$s->id]) || $family === null || self::family($s->name) !== $family) {
                    continue;
                }
                $start = $s->logged_at->getTimestamp();
                $end = $start + (int) round(((float) $s->duration_min) * 60);
                if ($at < $start - self::WINDOW_MIN * 60 || $at > $end + self::WINDOW_MIN * 60) {
                    continue;
                }
                if ($e->duration_min !== null && $s->duration_min !== null && (float) $s->duration_min > 0) {
                    $ratio = (float) $e->duration_min / (float) $s->duration_min;
                    if ($ratio < 0.5 || $ratio > 2) {
                        continue;
                    }
                }
                $gap = abs($at - $start);
                if ($gap < $bestGap) {
                    [$best, $bestGap] = [$s, $gap];
                }
            }
            if ($best !== null) {
                $taken[$best->id] = true;
                $out[$e->id] = $best->id;
            }
        }

        return $out;
    }

    /** Minutes of exercise, each workout once (duplicates left out). */
    public static function minutes(Collection $entries): float
    {
        $dupes = self::matches($entries);

        return (float) $entries->reject(fn ($e) => isset($dupes[$e->id]))->sum(fn ($e) => (float) $e->duration_min);
    }
}

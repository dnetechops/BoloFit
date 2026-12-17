<?php

namespace App\Services\Diary;

use App\Models\User;
use App\Services\Dashboard\DashboardService;
use App\Services\Nutrition\NutrientCatalog;
use App\Services\Nutrition\NutrientTotals;
use App\Services\Profile\CalorieTarget;
use Carbon\CarbonImmutable;
use Illuminate\Support\Collection;

/**
 * A Monday-to-Sunday week of daily totals in the user's profile timezone, for the Week tab.
 * Same rules as Today: kcal from saved meals, steps = the larger synced count, synced sleep wins.
 * One query per table for the whole week; entries are bucketed by their LOCAL date.
 */
class WeekService
{
    public function __construct(private NutrientTotals $nutrients) {}

    /** @param  string  $date  any day in the week: YYYY-MM-DD or "today" */
    public function week(User $user, string $date): array
    {
        $tz = $user->timezone ?: 'UTC';
        $today = CarbonImmutable::now($tz)->startOfDay();
        $day = $date === 'today' ? $today : CarbonImmutable::createFromFormat('!Y-m-d', $date, $tz);
        $start = $day->startOfWeek(CarbonImmutable::MONDAY);
        $end = $start->addDays(6);
        $window = [$start->utc(), $start->addWeek()->utc()];

        $in = fn ($relation) => $relation->where('logged_at', '>=', $window[0])->where('logged_at', '<', $window[1])->get()
            ->groupBy(fn ($e) => $e->logged_at->copy()->setTimezone($tz)->toDateString());
        $meals = $in($user->mealEntries()->with('items'));
        $exercises = $in($user->exerciseEntries());
        $water = $in($user->waterEntries());
        $sleep = $in($user->sleepEntries());
        $metrics = $user->dailyMetrics()
            ->whereBetween('day', [CarbonImmutable::createFromFormat('!Y-m-d', $start->toDateString()), CarbonImmutable::createFromFormat('!Y-m-d', $end->toDateString())])->get()
            ->groupBy(fn ($m) => $m->day->toDateString());

        $days = collect(range(0, 6))->map(function (int $i) use ($start, $today, $meals, $exercises, $water, $sleep, $metrics) {
            $d = $start->addDays($i);
            $key = $d->toDateString();
            $m = $meals->get($key, collect());
            $night = DashboardService::pickNight($sleep->get($key, collect()));
            $dm = DashboardService::mergeMetrics($metrics->get($key, collect()));

            return [
                'date' => $key,
                'future' => $d->greaterThan($today),
                'kcal_in' => round((float) $m->sum(fn ($x) => (float) $x->kcal_total)),
                'kcal_incomplete' => $m->contains(fn ($x) => $x->kcal_incomplete),
                'meals' => $m->count(),
                'water_ml' => (int) $water->get($key, collect())->sum('ml'),
                'exercise_min' => WorkoutMatcher::minutes($exercises->get($key, collect())),
                'sleep_hours' => $night->isEmpty() ? null : round((float) $night->sum(fn ($x) => (float) $x->hours), 2),
                'steps' => $dm['steps'],
                'active_kcal' => $dm['active_kcal'] === null ? null : round($dm['active_kcal']),
                'distance_km' => $dm['distance_km'],
                'resting_hr' => $dm['resting_hr'],
                'hrv_ms' => $dm['hrv_ms'],
            ];
        });

        return [
            'start' => $start->toDateString(),
            'end' => $end->toDateString(),
            'timezone' => $tz,
            'is_current' => $start->equalTo($today->startOfWeek(CarbonImmutable::MONDAY)),
            'water_goal_ml' => (int) $user->daily_water_goal_ml,
            'step_goal' => (int) $user->daily_step_goal,
            'kcal_goal' => CalorieTarget::for($user)['value'],
            'days' => $days,
            'averages' => $this->averages($days),
            'nutrient_averages' => $this->nutrientAverages($meals),
            'macro_averages' => $this->nutrientAverages($meals, NutrientCatalog::MACROS),
        ];
    }

    /** Each average is over the days that have that number, so an unlogged day doesn't drag it to zero. */
    private function averages(Collection $days): array
    {
        $avg = function (string $key, callable $has) use ($days) {
            $with = $days->filter($has);

            return $with->isEmpty() ? null : round($with->avg($key), 1);
        };

        return [
            'kcal_in' => $avg('kcal_in', fn ($d) => $d['meals'] > 0),
            'water_ml' => $avg('water_ml', fn ($d) => $d['water_ml'] > 0),
            'steps' => $avg('steps', fn ($d) => $d['steps'] !== null),
            'sleep_hours' => $avg('sleep_hours', fn ($d) => $d['sleep_hours'] !== null),
            'exercise_min' => $avg('exercise_min', fn ($d) => $d['exercise_min'] > 0),
            'distance_km' => $avg('distance_km', fn ($d) => $d['distance_km'] !== null),
            'resting_hr' => $avg('resting_hr', fn ($d) => $d['resting_hr'] !== null),
        ];
    }

    /**
     * Average per day over the days with meals. `incomplete` when any of those days had a food
     * we have no value for, so the real intake may be higher.
     */
    private function nutrientAverages(Collection $mealsByDay, array $catalog = NutrientCatalog::NUTRIENTS): array
    {
        $perDay = $mealsByDay->filter(fn ($m) => $m->isNotEmpty())->map(fn ($m) => collect($this->nutrients->forMeals($m, $catalog))->keyBy('key'));

        return collect($catalog)->map(fn ($n, $key) => [
            'key' => $key,
            'name' => $n['name'],
            'unit' => $n['unit'],
            'amount' => $perDay->isEmpty() ? null : round($perDay->avg(fn ($d) => $d[$key]['amount']), 2),
            'incomplete' => $perDay->contains(fn ($d) => $d[$key]['foods_counted'] < $d[$key]['foods_total']),
        ])->values()->all();
    }
}

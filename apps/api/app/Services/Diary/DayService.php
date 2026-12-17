<?php

namespace App\Services\Diary;

use App\Models\User;
use App\Services\Dashboard\DashboardService;
use App\Services\Nutrition\NutrientTotals;
use Carbon\CarbonImmutable;

/**
 * Everything a user logged on one LOCAL calendar day (their profile timezone).
 * Entries are stored in UTC; the day window is converted, so this is DB-agnostic.
 */
class DayService
{
    public function __construct(private NutrientTotals $nutrients) {}

    /** @param  string  $date  YYYY-MM-DD or "today" */
    public function forDate(User $user, string $date): array
    {
        $tz = $user->timezone ?: 'UTC';
        $start = $date === 'today'
            ? CarbonImmutable::now($tz)->startOfDay()
            : CarbonImmutable::createFromFormat('!Y-m-d', $date, $tz);
        $window = [$start->utc(), $start->addDay()->utc()];

        $meals = $user->mealEntries()->with('items')
            ->where('logged_at', '>=', $window[0])->where('logged_at', '<', $window[1])
            ->orderBy('logged_at')->orderBy('id')->get();
        $exercises = $user->exerciseEntries()
            ->where('logged_at', '>=', $window[0])->where('logged_at', '<', $window[1])
            ->orderBy('logged_at')->orderBy('id')->get();
        $water = $user->waterEntries()
            ->where('logged_at', '>=', $window[0])->where('logged_at', '<', $window[1])
            ->orderBy('logged_at')->orderBy('id')->get();
        $sleep = $user->sleepEntries()
            ->where('logged_at', '>=', $window[0])->where('logged_at', '<', $window[1])
            ->orderBy('logged_at')->orderBy('id')->get();

        return [
            'date' => $start->toDateString(),
            'timezone' => $tz,
            'kcal_in' => (float) $meals->sum(fn ($m) => (float) $m->kcal_total),
            'kcal_incomplete' => $meals->contains(fn ($m) => $m->kcal_incomplete),
            'water_ml' => (int) $water->sum('ml'),
            'water_goal_ml' => (int) $user->daily_water_goal_ml,
            // A workout said aloud and also synced from the phone counts once (WorkoutMatcher).
            'exercise_min' => WorkoutMatcher::minutes($exercises),
            'exercise_matches' => WorkoutMatcher::matches($exercises),
            // A synced night wins over a voice-logged one, as on Today and in the week view.
            'sleep_hours' => (float) DashboardService::pickNight($sleep)->sum(fn ($s) => (float) $s->hours),
            'nutrients' => $this->nutrients->forMeals($meals),
            'macros' => $this->nutrients->macrosForMeals($meals),
            'meals' => $meals,
            'exercises' => $exercises,
            'water' => $water,
            'sleep' => $sleep,
        ];
    }
}

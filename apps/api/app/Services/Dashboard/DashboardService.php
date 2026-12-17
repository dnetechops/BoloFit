<?php

namespace App\Services\Dashboard;

use App\Models\User;
use App\Services\Diary\DayService;
use App\Services\Profile\CalorieTarget;
use App\Services\Schedule\ScheduleService;
use Carbon\CarbonImmutable;
use Illuminate\Support\Collection;

/**
 * Everything the Today screen shows, in one call: what the user logged today (DayService),
 * what their phone synced (daily_metrics, synced sleep), and the next reminder.
 */
class DashboardService
{
    public const SLOTS = ['breakfast', 'lunch', 'snack', 'dinner'];

    public function __construct(private DayService $days, private ScheduleService $schedules) {}

    public function today(User $user, ?CarbonImmutable $now = null): array
    {
        $day = $this->days->forDate($user, 'today');

        // One row per source; if a user ever has two, the larger count is the truthful one
        // (both platforms already de-duplicate phone + watch within themselves).
        $metrics = $user->dailyMetrics()
            ->where('day', CarbonImmutable::createFromFormat('!Y-m-d', $day['date']))
            ->get();

        return [
            'day' => $day,
            ...self::mergeMetrics($metrics),
            'step_goal' => (int) $user->daily_step_goal,
            'kcal_goal' => CalorieTarget::for($user)['value'],
            'synced_at' => $user->dailyMetrics()->max('updated_at'),
            'sleep' => $this->lastNight($day['sleep']),
            'meals_by_slot' => collect(self::SLOTS)
                ->map(fn ($slot) => ['slot' => $slot, 'meals' => $day['meals']->where('meal_slot', $slot)->values()])
                ->filter(fn ($g) => $g['meals']->isNotEmpty())
                ->values(),
            'next_reminder' => $this->schedules->next($user, $now),
        ];
    }

    /**
     * Sleep that ended today (you wake up into the day it counts for). If the phone synced any,
     * use only synced entries: a voice "slept 7 hours" on top of the watch's night would double it.
     */
    private function lastNight($entries): ?array
    {
        if ($entries->isEmpty()) {
            return null;
        }
        $use = self::pickNight($entries);
        $synced = $entries->where('source', '!=', 'manual');

        return [
            'hours' => round((float) $use->sum(fn ($s) => (float) $s->hours), 2),
            'started_at' => $use->min('started_at'),
            'ended_at' => $use->max('logged_at'),
            'source' => $use->first()->source,
            // Editable only when it is one entry the user logged here (synced sleep is read-only).
            'id' => $use->count() === 1 && $synced->isEmpty() ? $use->first()->id : null,
        ];
    }

    /**
     * One day's synced numbers from its rows (one per source). Counts take the larger value
     * (both platforms already de-duplicate phone + watch). Heart numbers are averages, so they
     * aren't mixed: each comes from the busiest source that has it. HRV says how it was measured
     * (HealthKit: SDNN, Health Connect: RMSSD), because the two are not comparable.
     *
     * @return array{steps:?int, active_kcal:?float, distance_km:?float, floors:?int, resting_hr:?int, avg_hr:?int, hrv_ms:?float, hrv_method:?string}
     */
    public static function mergeMetrics(Collection $rows): array
    {
        $max = fn (string $k) => $rows->max($k);
        $busiest = $rows->sortByDesc(fn ($r) => (int) $r->steps)->values();
        $pick = fn (string $k) => $busiest->first(fn ($r) => $r->{$k} !== null);
        $hrv = $pick('hrv_ms');

        return [
            'steps' => $max('steps') === null ? null : (int) $max('steps'),
            'active_kcal' => $max('active_kcal') === null ? null : (float) $max('active_kcal'),
            'distance_km' => $max('distance_km') === null ? null : round((float) $max('distance_km'), 2),
            'floors' => $max('floors') === null ? null : (int) $max('floors'),
            'resting_hr' => ($r = $pick('resting_hr')) ? (int) $r->resting_hr : null,
            'avg_hr' => ($r = $pick('avg_hr')) ? (int) $r->avg_hr : null,
            'hrv_ms' => $hrv ? round((float) $hrv->hrv_ms, 1) : null,
            'hrv_method' => $hrv ? ($hrv->source === 'healthkit' ? 'sdnn' : 'rmssd') : null,
        ];
    }

    /**
     * Which of a day's sleep entries count. If the phone synced any, only those: a voice
     * "slept 7 hours" on top of the watch's night would double it. Shared with WeekService.
     */
    public static function pickNight(Collection $entries): Collection
    {
        $synced = $entries->where('source', '!=', 'manual');

        return $synced->isNotEmpty() ? $synced : $entries;
    }
}

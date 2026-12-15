<?php

namespace App\Services\Dashboard;

use App\Models\User;
use App\Services\Diary\DayService;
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
            'steps' => $metrics->max('steps'),
            'active_kcal' => $metrics->max('active_kcal'),
            'step_goal' => (int) $user->daily_step_goal,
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
     * Which of a day's sleep entries count. If the phone synced any, only those: a voice
     * "slept 7 hours" on top of the watch's night would double it. Shared with WeekService.
     */
    public static function pickNight(Collection $entries): Collection
    {
        $synced = $entries->where('source', '!=', 'manual');

        return $synced->isNotEmpty() ? $synced : $entries;
    }
}

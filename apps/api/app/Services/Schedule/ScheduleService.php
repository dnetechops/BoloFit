<?php

namespace App\Services\Schedule;

use App\Models\Schedule;
use App\Models\User;
use Carbon\CarbonImmutable;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;

/**
 * Recurring reminders. The server stores them; the phone turns them into local notifications
 * (times are the user's local wall-clock time, so DST and travel are the phone's job).
 * Voice logs change schedules too, via VoiceLogCommitter.
 */
class ScheduleService
{
    public const TYPES = ['meal', 'gym', 'exercise', 'water', 'sleep', 'custom'];

    public const DAYS = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];

    /** iOS keeps at most 64 pending local notifications; a weekly schedule can use 7. */
    public const MAX_PER_USER = 30;

    /** Shared input clean-up: "7:00" -> "07:00", "07:00:00" -> "07:00", days lowercased. */
    public static function prepare(Request $request): void
    {
        if (is_string($request->input('time')) && preg_match('/^(\d{1,2}):(\d{2})(?::\d{2})?$/', trim($request->input('time')), $m)) {
            $request->merge(['time' => sprintf('%02d:%s', (int) $m[1], $m[2])]);
        }
        if (is_array($request->input('days'))) {
            $request->merge(['days' => array_map(fn ($d) => is_string($d) ? mb_strtolower(trim($d)) : $d, $request->input('days'))]);
        }
        if (is_string($request->input('label'))) {
            $request->merge(['label' => trim($request->input('label'))]);
        }
    }

    /** All of the user's schedules, active first, then by time of day. */
    public function list(User $user): Collection
    {
        return $user->schedules()->get()
            ->sortBy(fn (Schedule $s) => [! $s->active, $s->time ?? '99:99', $s->id])
            ->values();
    }

    public function create(User $user, array $data): Schedule
    {
        if ($user->schedules()->count() >= self::MAX_PER_USER) {
            throw ValidationException::withMessages([
                'type' => 'You can have up to '.self::MAX_PER_USER.' reminders. Delete one first.',
            ]);
        }

        return $user->schedules()->create([
            'type' => $data['type'],
            'label' => $data['label'],
            'time' => $data['time'],
            'days' => self::sortDays($data['days']),
            'active' => $data['active'] ?? true,
        ])->refresh();
    }

    public function update(Schedule $schedule, array $data): Schedule
    {
        if (isset($data['days'])) {
            $data['days'] = self::sortDays($data['days']);
        }
        $schedule->update($data);

        return $schedule->refresh();
    }

    public function delete(Schedule $schedule): void
    {
        $schedule->delete();
    }

    /**
     * The next time any active reminder fires, in the user's profile timezone (dashboard hint).
     *
     * @return array{schedule: Schedule, at: CarbonImmutable}|null
     */
    public function next(User $user, ?CarbonImmutable $now = null): ?array
    {
        $tz = $user->timezone ?: 'UTC';
        $now = ($now ?? CarbonImmutable::now())->setTimezone($tz);
        $best = null;

        foreach ($user->schedules()->where('active', true)->whereNotNull('time')->get() as $s) {
            [$h, $m] = array_map('intval', explode(':', substr((string) $s->time, 0, 5)));
            for ($i = 0; $i <= 7; $i++) {
                $at = $now->startOfDay()->addDays($i)->setTime($h, $m);
                if ($at->lessThanOrEqualTo($now) || ! in_array(strtolower($at->format('D')), $s->days ?? [], true)) {
                    continue;
                }
                if ($best === null || $at->lessThan($best['at'])) {
                    $best = ['schedule' => $s, 'at' => $at];
                }
                break;
            }
        }

        return $best;
    }

    /** @param  string[]  $days */
    public static function sortDays(array $days): array
    {
        return array_values(array_intersect(self::DAYS, $days));
    }
}

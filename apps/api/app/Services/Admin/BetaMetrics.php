<?php

namespace App\Services\Admin;

use App\Models\OwnFood;
use App\Models\User;
use App\Models\VoiceLog;
use Carbon\CarbonImmutable;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;

/**
 * The PRFAQ's v1 success metrics for /admin/metrics (M28): retention, how meals are logged, parser
 * health and unknown foods. Counts and rates only, never anyone's logs. Admin accounts are left out
 * (they are us, not beta users). Days are UTC, counted from each person's sign-up time.
 *
 * "Active" = sent a log that day (voice, typed or a usual-meal chip), whatever happened to it.
 * Health sync does not count: it runs in the background without the person.
 */
class BetaMetrics
{
    public const RETENTION_DAYS = [1, 7, 30];

    /** A name from My foods is shown once this many different people added it. */
    public const MIN_PEOPLE = 3;

    private ?array $excluded = null;

    /**
     * One row per sign-up week (Monday, UTC), newest first, then 'all'. A day-N cell counts only the
     * people whose day N is over: pct is null until someone is eligible.
     *
     * @return list<array{week: string, signed_up: int, days: array<int, array{eligible: int, returned: int, pct: int|null}>}>
     */
    public function retention(?CarbonImmutable $now = null, int $weeks = 12): array
    {
        $now ??= CarbonImmutable::now('UTC');
        $since = $now->utc()->startOfWeek()->subWeeks($weeks - 1);
        $users = User::query()->where('created_at', '>=', $since)->whereNotIn('id', $this->excludedIds())
            ->get(['id', 'created_at']);

        $logs = VoiceLog::query()->whereIn('user_id', $users->pluck('id'))->where('created_at', '>=', $since)
            ->get(['user_id', 'created_at'])->groupBy('user_id');

        $row = fn (string $week, Collection $people) => [
            'week' => $week,
            'signed_up' => $people->count(),
            'days' => collect(self::RETENTION_DAYS)->mapWithKeys(function (int $n) use ($people, $logs, $now) {
                $eligible = $people->filter(fn ($u) => $u->created_at->copy()->addDays($n + 1)->lte($now));
                $returned = $eligible->filter(function ($u) use ($logs, $n) {
                    $from = $u->created_at->copy()->addDays($n);
                    $to = $from->copy()->addDay();

                    return ($logs[$u->id] ?? collect())->contains(fn ($l) => $l->created_at->gte($from) && $l->created_at->lt($to));
                });

                return [$n => ['eligible' => $eligible->count(), 'returned' => $returned->count(),
                    'pct' => $eligible->isEmpty() ? null : (int) round(100 * $returned->count() / $eligible->count())]];
            })->all(),
        ];

        $rows = $users->groupBy(fn ($u) => $u->created_at->copy()->utc()->startOfWeek()->toDateString())
            ->sortKeysDesc()->map(fn ($people, $week) => $row($week, $people))->values()->all();
        $rows[] = $row('all', $users);

        return $rows;
    }

    /**
     * Saved logs and meals in the last $days by how they were made: voice, typed or a usual-meal chip.
     *
     * @return array{logs: array<string, int>, meals: array<string, int>, voice_meal_pct: int|null}
     */
    public function logMix(int $days = 30): array
    {
        $method = "CASE WHEN voice_logs.origin = 'repeat' THEN 'usual' WHEN voice_logs.source = 'voice' THEN 'voice' ELSE 'typed' END";
        $base = fn ($q) => $q->where('voice_logs.created_at', '>=', now()->subDays($days))
            ->whereNotIn('voice_logs.user_id', $this->excludedIds());

        $logs = $base(DB::table('voice_logs')->where('status', 'confirmed'))
            ->selectRaw("$method as method, count(*) as n")->groupByRaw($method)->pluck('n', 'method');
        $meals = $base(DB::table('meal_entries')->join('voice_logs', 'voice_logs.id', '=', 'meal_entries.voice_log_id'))
            ->selectRaw("$method as method, count(*) as n")->groupByRaw($method)->pluck('n', 'method');

        $fill = fn (Collection $c) => collect(['voice', 'typed', 'usual'])->mapWithKeys(fn ($k) => [$k => (int) ($c[$k] ?? 0)])->all();
        $meals = $fill($meals);
        $total = array_sum($meals);

        return ['logs' => $fill($logs), 'meals' => $meals,
            'voice_meal_pct' => $total === 0 ? null : (int) round(100 * $meals['voice'] / $total)];
    }

    /**
     * What happened to logs the parser (Groq) read in the last $days. Usual-meal chips are left out:
     * they never reach the parser. "Abandoned" = a draft left for over an hour.
     *
     * @return array{total: int, confirmed: int, discarded: int, failed: int, abandoned: int, pending: int,
     *     confirmed_pct: int|null, failed_pct: int|null, discarded_pct: int|null, abandoned_pct: int|null}
     */
    public function parser(int $days = 30): array
    {
        $rows = VoiceLog::query()->where('created_at', '>=', now()->subDays($days))->whereNull('origin')
            ->whereNotIn('user_id', $this->excludedIds())->get(['status', 'created_at']);
        $hourAgo = now()->subHour();

        $out = [
            'total' => $rows->count(),
            'confirmed' => $rows->where('status', 'confirmed')->count(),
            'discarded' => $rows->where('status', 'discarded')->count(),
            'failed' => $rows->where('status', 'failed')->count(),
            'abandoned' => $rows->filter(fn ($l) => $l->status === 'draft' && $l->created_at->lt($hourAgo))->count(),
        ];
        $out['pending'] = $out['total'] - $out['confirmed'] - $out['discarded'] - $out['failed'] - $out['abandoned'];
        foreach (['confirmed', 'failed', 'discarded', 'abandoned'] as $k) {
            $out["{$k}_pct"] = $out['total'] === 0 ? null : (int) round(100 * $out[$k] / $out['total']);
        }

        return $out;
    }

    /**
     * Saved food items in the last $days by where their calories came from, plus names people added
     * in My foods (only when MIN_PEOPLE different people added one: no one-person trails).
     *
     * @return array{items: int, food_list: int, own: int, unknown: int, unknown_pct: int|null, own_names: Collection}
     */
    public function foods(int $days = 30, int $limit = 15): array
    {
        $items = DB::table('meal_items')->join('meal_entries', 'meal_entries.id', '=', 'meal_items.meal_entry_id')
            ->where('meal_items.created_at', '>=', now()->subDays($days))
            ->whereNotIn('meal_entries.user_id', $this->excludedIds())
            ->selectRaw('count(*) as total')
            ->selectRaw('sum(case when meal_items.kcal is null then 1 else 0 end) as unknown')
            ->selectRaw('sum(case when meal_items.kcal is not null and meal_items.food_id is null then 1 else 0 end) as own')
            ->first();

        $total = (int) $items->total;
        $unknown = (int) $items->unknown;
        $own = (int) $items->own;

        $names = OwnFood::query()->whereNotIn('user_id', $this->excludedIds())
            ->selectRaw('name_key, min(name) as name, count(distinct user_id) as people')
            ->groupBy('name_key')->havingRaw('count(distinct user_id) >= ?', [self::MIN_PEOPLE])
            ->orderByDesc('people')->orderBy('name_key')->limit($limit)->get();

        return ['items' => $total, 'food_list' => $total - $unknown - $own, 'own' => $own, 'unknown' => $unknown,
            'unknown_pct' => $total === 0 ? null : (int) round(100 * $unknown / $total), 'own_names' => $names];
    }

    /**
     * Last $weeks weeks (Monday, UTC), oldest first: people who logged and logs sent.
     *
     * @return list<array{week: string, active: int, logs: int}>
     */
    public function weekly(?CarbonImmutable $now = null, int $weeks = 8): array
    {
        $now ??= CarbonImmutable::now('UTC');
        $since = $now->utc()->startOfWeek()->subWeeks($weeks - 1);
        $logs = VoiceLog::query()->where('created_at', '>=', $since)->whereNotIn('user_id', $this->excludedIds())
            ->get(['user_id', 'created_at'])
            ->groupBy(fn ($l) => $l->created_at->copy()->utc()->startOfWeek()->toDateString());

        return collect(range(0, $weeks - 1))->map(function (int $i) use ($since, $logs) {
            $week = $since->addWeeks($i)->toDateString();
            $in = $logs[$week] ?? collect();

            return ['week' => $week, 'active' => $in->pluck('user_id')->unique()->count(), 'logs' => $in->count()];
        })->all();
    }

    /** @return list<int> */
    private function excludedIds(): array
    {
        return $this->excluded ??= User::query()
            ->whereIn(DB::raw('lower(email)'), config('admin.emails', []))->pluck('id')->all();
    }
}

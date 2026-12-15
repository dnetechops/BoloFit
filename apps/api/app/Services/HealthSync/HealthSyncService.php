<?php

namespace App\Services\HealthSync;

use App\Models\User;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\DB;

/**
 * Read-only sync from HealthKit / Health Connect. The phone sends batches; every
 * batch is idempotent: rows are matched on a natural key and updated in place,
 * so retries and overlapping windows never create duplicates.
 *
 * Keys: daily metrics (user, day, source); workouts and sleep (user, source, external_id).
 * Times arrive as ISO 8601 with an offset and are stored in UTC.
 */
class HealthSyncService
{
    public const SOURCES = ['healthkit', 'health_connect'];

    /** @return array{received:int, created:int, updated:int} */
    public function dailyMetrics(User $user, string $source, array $rows): array
    {
        return $this->each($rows, function (array $r) use ($user, $source) {
            // Bind the day as a Carbon so SQLite (text) and MySQL (DATE) match the stored value.
            $metric = $user->dailyMetrics()->firstOrNew([
                'day' => CarbonImmutable::createFromFormat('!Y-m-d', $r['day']),
                'source' => $source,
            ]);
            $metric->fill([
                'steps' => $r['steps'] ?? null,
                'active_kcal' => $r['active_kcal'] ?? null,
                'resting_hr' => $r['resting_hr'] ?? null,
            ])->save();

            return $metric->wasRecentlyCreated;
        });
    }

    /** @return array{received:int, created:int, updated:int} */
    public function workouts(User $user, string $source, array $rows): array
    {
        return $this->each($rows, function (array $r) use ($user, $source) {
            $start = $this->utc($r['started_at']);
            $end = $this->utc($r['ended_at']);
            $entry = $user->exerciseEntries()->firstOrNew([
                'source' => $source,
                'external_id' => $r['external_id'],
            ]);
            $entry->fill([
                'name' => $r['name'],
                'logged_at' => $start,
                'duration_min' => round($start->diffInSeconds($end) / 60, 1),
                'distance_km' => $r['distance_km'] ?? null,
            ])->save();

            return $entry->wasRecentlyCreated;
        });
    }

    /** @return array{received:int, created:int, updated:int} */
    public function sleep(User $user, string $source, array $rows): array
    {
        return $this->each($rows, function (array $r) use ($user, $source) {
            $start = $this->utc($r['started_at']);
            $end = $this->utc($r['ended_at']);
            $span = $start->diffInSeconds($end) / 3600;
            $entry = $user->sleepEntries()->firstOrNew([
                'source' => $source,
                'external_id' => $r['external_id'],
            ]);
            $entry->fill([
                'started_at' => $start,
                // Asleep time if the phone sent it (excludes awake stretches), else the span.
                'hours' => round(min((float) ($r['hours'] ?? $span), $span), 2),
                // A night counts on the day you wake up.
                'logged_at' => $end,
            ])->save();

            return $entry->wasRecentlyCreated;
        });
    }

    /** @param  callable(array): bool  $save  returns true when it created a row */
    private function each(array $rows, callable $save): array
    {
        return DB::transaction(function () use ($rows, $save) {
            $created = 0;
            foreach ($rows as $r) {
                $created += $save($r) ? 1 : 0;
            }

            return ['received' => count($rows), 'created' => $created, 'updated' => count($rows) - $created];
        });
    }

    private function utc(string $iso): CarbonImmutable
    {
        return CarbonImmutable::parse($iso)->utc();
    }
}

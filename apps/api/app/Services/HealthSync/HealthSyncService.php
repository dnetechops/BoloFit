<?php

namespace App\Services\HealthSync;

use App\Models\User;
use App\Services\HealthProfile\BodyMeasurementService;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\DB;

/**
 * Read-only sync from HealthKit / Health Connect. The phone sends batches; every
 * batch is idempotent: rows are matched on a natural key and updated in place,
 * so retries and overlapping windows never create duplicates.
 *
 * Keys: daily metrics (user, day, source); workouts and sleep (user, source, external_id);
 * body (user, kind, day), shared with what the user types in the app.
 * Times arrive as ISO 8601 with an offset and are stored in UTC.
 */
class HealthSyncService
{
    public const SOURCES = ['healthkit', 'health_connect'];

    public function __construct(private BodyMeasurementService $body) {}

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
                'distance_km' => $r['distance_km'] ?? null,
                'floors' => $r['floors'] ?? null,
                'resting_hr' => $r['resting_hr'] ?? null,
                'avg_hr' => $r['avg_hr'] ?? null,
                'hrv_ms' => $r['hrv_ms'] ?? null,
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

    /**
     * Weight (kg) and body fat (%) from a scale, one reading per local day (the phone sends
     * the day's last). A value the user typed in the app that day wins: it is never replaced.
     *
     * @return array{received:int, created:int, updated:int}
     */
    public function body(User $user, string $source, array $rows): array
    {
        $received = 0;
        $created = 0;
        $this->each($rows, function (array $r) use ($user, $source, &$received, &$created) {
            foreach (['weight' => 'weight_kg', 'body_fat' => 'body_fat_pct'] as $kind => $field) {
                if (($r[$field] ?? null) === null) {
                    continue;
                }
                $received++;
                $created += $this->body->recordSynced($user, $kind, (float) $r[$field], $r['day'], $source) ? 1 : 0;
            }

            return false;
        });

        return ['received' => $received, 'created' => $created, 'updated' => $received - $created];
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

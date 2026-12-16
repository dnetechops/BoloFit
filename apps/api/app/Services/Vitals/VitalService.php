<?php

namespace App\Services\Vitals;

use App\Models\User;
use App\Models\VitalReading;
use App\Services\HealthProfile\HealthConsentService;
use Carbon\CarbonImmutable;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;

/** Vitals for the signed-in user only. Every call checks the `vitals` consent first. */
class VitalService
{
    public function __construct(private HealthConsentService $consents) {}

    /**
     * Idempotent upsert on (user, source, external_id). Times arrive with an offset, stored in UTC.
     *
     * @return array{received:int, created:int, updated:int}
     */
    public function sync(User $user, string $source, array $rows): array
    {
        $this->consents->ensure($user, HealthConsentService::VITALS);

        return DB::transaction(function () use ($user, $source, $rows) {
            $created = 0;
            foreach ($rows as $r) {
                $reading = VitalReading::firstOrNew([
                    'user_id' => $user->id,
                    'source' => $source,
                    'external_id' => $r['external_id'],
                ]);
                $reading->fill([
                    'kind' => $r['kind'],
                    'value' => round((float) $r['value'], 2),
                    'value2' => $r['kind'] === 'bp' ? round((float) $r['value2'], 2) : null,
                    'measured_at' => CarbonImmutable::parse($r['measured_at'])->utc(),
                ])->save();
                $created += $reading->wasRecentlyCreated ? 1 : 0;
            }

            return ['received' => count($rows), 'created' => $created, 'updated' => count($rows) - $created];
        });
    }

    /** Newest first; one kind or all, over the last $days days. */
    public function list(User $user, ?string $kind, int $days): Collection
    {
        $this->consents->ensure($user, HealthConsentService::VITALS);

        return VitalReading::where('user_id', $user->id)
            ->when($kind, fn ($q) => $q->where('kind', $kind))
            ->where('measured_at', '>=', now()->subDays($days))
            ->orderByDesc('measured_at')->orderByDesc('id')->get();
    }
}

<?php

namespace App\Services\HealthProfile;

use App\Models\BodyMeasurement;
use App\Models\User;
use Carbon\CarbonImmutable;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;

/**
 * Weight (kg) and waist (cm) over time, one value per kind per local day.
 * The profile's weight_kg always mirrors the newest weight, so the profile and the history agree.
 */
class BodyMeasurementService
{
    /** What the user can type in the app. */
    public const KINDS = ['weight', 'waist'];

    /** Everything a history can hold: body fat (%) only comes from a smart scale via Health sync. */
    public const ALL_KINDS = ['weight', 'waist', 'body_fat'];

    /** Oldest first, for charts. */
    public function list(User $user, string $kind, ?CarbonImmutable $from = null): Collection
    {
        return BodyMeasurement::where('user_id', $user->id)->where('kind', $kind)
            ->when($from, fn ($q) => $q->where('measured_on', '>=', $from->startOfDay()))
            ->orderBy('measured_on')->get();
    }

    /** Upsert: a second weight on the same day replaces the first. Returns [measurement, created]. */
    public function record(User $user, string $kind, float $value, ?string $measuredOn = null): array
    {
        $day = $measuredOn ?? CarbonImmutable::now($user->timezone ?: 'UTC')->toDateString();
        $dayDate = CarbonImmutable::createFromFormat('!Y-m-d', $day);

        return DB::transaction(function () use ($user, $kind, $value, $dayDate) {
            $m = BodyMeasurement::where('user_id', $user->id)->where('kind', $kind)
                ->whereDate('measured_on', $dayDate->toDateString())->first();
            $created = $m === null;
            $m ??= new BodyMeasurement(['user_id' => $user->id, 'kind' => $kind, 'measured_on' => $dayDate]);
            $m->fill(['value' => round($value, 2), 'source' => 'manual'])->save();
            $this->syncProfile($user, $kind);

            return [$m->refresh(), $created];
        });
    }

    /**
     * From Apple Health / Health Connect. Replaces an earlier synced value for that day, never
     * one the user entered here. Returns true when it created a row.
     */
    public function recordSynced(User $user, string $kind, float $value, string $day, string $source): bool
    {
        $dayDate = CarbonImmutable::createFromFormat('!Y-m-d', $day);

        return DB::transaction(function () use ($user, $kind, $value, $dayDate, $source) {
            $m = BodyMeasurement::where('user_id', $user->id)->where('kind', $kind)
                ->whereDate('measured_on', $dayDate->toDateString())->first();
            if ($m?->source === 'manual') {
                return false;
            }
            $created = $m === null;
            $m ??= new BodyMeasurement(['user_id' => $user->id, 'kind' => $kind, 'measured_on' => $dayDate]);
            $m->fill(['value' => round($value, 2), 'source' => $source])->save();
            $this->syncProfile($user, $kind);

            return $created;
        });
    }

    public function find(User $user, int $id): BodyMeasurement
    {
        return BodyMeasurement::where('user_id', $user->id)->findOrFail($id);
    }

    public function delete(User $user, BodyMeasurement $m): void
    {
        DB::transaction(function () use ($user, $m) {
            $m->delete();
            $this->syncProfile($user, $m->kind);
        });
    }

    /** Keeps users.weight_kg equal to the newest weight (to 0.1 kg). With no history left, the profile value stays. */
    private function syncProfile(User $user, string $kind): void
    {
        if ($kind !== 'weight') {
            return;
        }
        $latest = BodyMeasurement::where('user_id', $user->id)->where('kind', 'weight')
            ->orderByDesc('measured_on')->value('value');
        // users.weight_kg holds one decimal; the history keeps two (so lb round-trips).
        if ($latest !== null && round((float) $user->weight_kg, 1) !== round((float) $latest, 1)) {
            $user->forceFill(['weight_kg' => round((float) $latest, 1)])->save();
        }
    }
}

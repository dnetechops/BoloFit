<?php

namespace App\Services\HealthProfile;

use App\Models\LabResult;
use App\Models\User;
use Illuminate\Support\Collection;

/** Lab results for the signed-in user only. Every call checks consent first. */
class LabResultService
{
    public function __construct(private HealthConsentService $consents) {}

    /** Newest first; one marker or all. */
    public function list(User $user, ?string $marker = null): Collection
    {
        $this->consents->ensure($user);

        return LabResult::where('user_id', $user->id)
            ->when($marker, fn ($q) => $q->where('marker', $marker))
            ->orderByDesc('taken_on')->orderByDesc('id')->get();
    }

    public function find(User $user, int $id): LabResult
    {
        $this->consents->ensure($user);

        return LabResult::where('user_id', $user->id)->findOrFail($id);
    }

    /** @param  array<string, mixed>  $data  validated */
    public function create(User $user, array $data): LabResult
    {
        $this->consents->ensure($user);

        return LabResult::create(['user_id' => $user->id] + $this->normalise($data + ['source' => 'manual']));
    }

    /** @param  array<string, mixed>  $data  validated; marker + unit are re-checked together */
    public function update(LabResult $result, array $data): LabResult
    {
        $result->fill($this->normalise($data + $result->only(['marker', 'value', 'unit'])))->save();

        return $result->refresh();
    }

    public function delete(LabResult $result): void
    {
        $result->delete();
    }

    /** Adds value_std, so charts work across reports printed in different units. */
    private function normalise(array $data): array
    {
        $data['value_std'] = BiomarkerCatalog::toStandard($data['marker'], (float) $data['value'], $data['unit']);

        return $data;
    }
}

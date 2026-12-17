<?php

namespace App\Services\Account;

use App\Models\BodyMeasurement;
use App\Models\HealthConsent;
use App\Models\LabResult;
use App\Models\OwnFood;
use App\Models\User;
use App\Models\VitalReading;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\ValidationException;

/**
 * The user's rights over their own account (DPDP / PIPEDA): a full export, and deletion.
 * Deletion is immediate and permanent; database backups age out on their own schedule.
 */
class AccountService
{
    /** Everything we hold about the user, newest first. AccountExportResource shapes it. */
    public function export(User $user): array
    {
        $byNewest = fn ($q) => $q->orderByDesc('logged_at')->orderByDesc('id')->get();

        return [
            'user' => $user,
            'meals' => $byNewest($user->mealEntries()->with('items')),
            'exercises' => $byNewest($user->exerciseEntries()),
            'water' => $byNewest($user->waterEntries()),
            'sleep' => $byNewest($user->sleepEntries()),
            'schedules' => $user->schedules()->orderBy('id')->get(),
            'daily_metrics' => $user->dailyMetrics()->orderByDesc('day')->get(),
            'voice_logs' => $user->voiceLogs()->orderByDesc('created_at')->orderByDesc('id')->get(),
            'body_measurements' => BodyMeasurement::where('user_id', $user->id)->orderByDesc('measured_on')->orderBy('kind')->get(),
            'lab_results' => LabResult::where('user_id', $user->id)->orderByDesc('taken_on')->orderByDesc('id')->get(),
            'vital_readings' => VitalReading::where('user_id', $user->id)->orderByDesc('measured_at')->get(),
            'own_foods' => OwnFood::where('user_id', $user->id)->orderBy('name')->get(),
            'health_consents' => HealthConsent::where('user_id', $user->id)->orderByDesc('granted_at')->get(),
        ];
    }

    /** Re-checks the password, then removes the user, every entry (FK cascade) and every token. */
    public function delete(User $user, string $password): void
    {
        if (! Hash::check($password, $user->password)) {
            throw ValidationException::withMessages(['password' => 'That password is not right.']);
        }

        DB::transaction(function () use ($user) {
            $user->tokens()->delete();
            $user->delete();
        });
    }
}

<?php

namespace App\Services\VoiceLog;

use App\Models\User;
use App\Models\VoiceLog;
use Illuminate\Support\Facades\DB;
use Symfony\Component\HttpKernel\Exception\ConflictHttpException;

/**
 * Confirm = reconcile the edited draft, then commit it exactly once.
 * The row lock makes a double-tap (two concurrent confirms) produce one save and one 409.
 * SQLite ignores FOR UPDATE, but it serialises writers anyway.
 */
class VoiceLogConfirmer
{
    public function __construct(
        private DraftReconciler $reconciler,
        private VoiceLogCommitter $committer,
    ) {}

    /** @return array{log: VoiceLog, saved: array} */
    public function confirm(User $user, VoiceLog $log, array $draft): array
    {
        return DB::transaction(function () use ($user, $log, $draft) {
            $locked = VoiceLog::query()->whereKey($log->id)->lockForUpdate()->firstOrFail();

            if ($locked->status !== 'draft') {
                throw new ConflictHttpException('This log was already '.($locked->status === 'confirmed' ? 'saved' : 'processed').'.');
            }

            $clean = $this->reconciler->reconcile($draft, $locked->timezone ?? $user->timezone ?? 'UTC');
            $saved = $this->committer->commit($user, $locked, $clean);

            return ['log' => $locked->refresh(), 'saved' => $saved];
        });
    }
}

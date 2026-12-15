<?php

namespace App\Exceptions;

use Illuminate\Http\JsonResponse;
use RuntimeException;

/** Workouts and sleep synced from Apple Health / Health Connect are read-only: the next sync would undo an edit. */
class SyncedEntryReadOnly extends RuntimeException
{
    public function __construct()
    {
        parent::__construct('This entry was synced from your health app. Edit or delete it there.');
    }

    public function render(): JsonResponse
    {
        return response()->json(['message' => $this->getMessage(), 'code' => 'synced_entry_read_only'], 409);
    }
}

<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Api\V1\AuthenticatedRequest;
use App\Http\Requests\Api\V1\UpdateSleepRequest;
use App\Http\Resources\Api\V1\SleepEntryResource;
use App\Models\SleepEntry;
use App\Services\Diary\EntryEditor;
use Illuminate\Http\Response;

/** Edit or delete one of the signed-in user's saved entries. Ids are looked up inside the user's own rows. */
class SleepController extends Controller
{
    public function update(UpdateSleepRequest $request, int $id, EntryEditor $editor): SleepEntryResource
    {
        $user = $request->user();

        return SleepEntryResource::make($editor->updateSleep($user, $this->own($request, $id), $request->validated()));
    }

    public function destroy(AuthenticatedRequest $request, int $id, EntryEditor $editor): Response
    {
        $editor->delete($this->own($request, $id));

        return response()->noContent();
    }

    private function own(AuthenticatedRequest|UpdateSleepRequest $request, int $id): SleepEntry
    {
        return $request->user()->sleepEntries()->findOrFail($id);
    }
}

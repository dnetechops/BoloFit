<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Api\V1\AuthenticatedRequest;
use App\Http\Requests\Api\V1\UpdateExerciseRequest;
use App\Http\Resources\Api\V1\ExerciseEntryResource;
use App\Models\ExerciseEntry;
use App\Services\Diary\EntryEditor;
use Illuminate\Http\Response;

/** Edit or delete one of the signed-in user's saved entries. Ids are looked up inside the user's own rows. */
class ExerciseController extends Controller
{
    public function update(UpdateExerciseRequest $request, int $id, EntryEditor $editor): ExerciseEntryResource
    {
        $user = $request->user();

        return ExerciseEntryResource::make($editor->updateExercise($user, $this->own($request, $id), $request->validated()));
    }

    public function destroy(AuthenticatedRequest $request, int $id, EntryEditor $editor): Response
    {
        $editor->delete($this->own($request, $id));

        return response()->noContent();
    }

    private function own(AuthenticatedRequest|UpdateExerciseRequest $request, int $id): ExerciseEntry
    {
        return $request->user()->exerciseEntries()->findOrFail($id);
    }
}

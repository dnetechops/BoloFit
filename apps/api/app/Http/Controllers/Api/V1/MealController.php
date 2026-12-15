<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Api\V1\AuthenticatedRequest;
use App\Http\Requests\Api\V1\UpdateMealRequest;
use App\Http\Resources\Api\V1\MealEntryResource;
use App\Models\MealEntry;
use App\Services\Diary\EntryEditor;
use Illuminate\Http\Response;

/** Edit or delete one of the signed-in user's saved entries. Ids are looked up inside the user's own rows. */
class MealController extends Controller
{
    public function update(UpdateMealRequest $request, int $id, EntryEditor $editor): MealEntryResource
    {
        $user = $request->user();

        return MealEntryResource::make($editor->updateMeal($user, $this->own($request, $id), $request->validated()));
    }

    public function destroy(AuthenticatedRequest $request, int $id, EntryEditor $editor): Response
    {
        $editor->delete($this->own($request, $id));

        return response()->noContent();
    }

    private function own(AuthenticatedRequest|UpdateMealRequest $request, int $id): MealEntry
    {
        return $request->user()->mealEntries()->findOrFail($id);
    }
}

<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Api\V1\AuthenticatedRequest;
use App\Http\Requests\Api\V1\UpdateWaterRequest;
use App\Http\Resources\Api\V1\WaterEntryResource;
use App\Models\WaterEntry;
use App\Services\Diary\EntryEditor;
use Illuminate\Http\Response;

/** Edit or delete one of the signed-in user's saved entries. Ids are looked up inside the user's own rows. */
class WaterController extends Controller
{
    public function update(UpdateWaterRequest $request, int $id, EntryEditor $editor): WaterEntryResource
    {
        $user = $request->user();

        return WaterEntryResource::make($editor->updateWater($user, $this->own($request, $id), $request->validated()));
    }

    public function destroy(AuthenticatedRequest $request, int $id, EntryEditor $editor): Response
    {
        $editor->delete($this->own($request, $id));

        return response()->noContent();
    }

    private function own(AuthenticatedRequest|UpdateWaterRequest $request, int $id): WaterEntry
    {
        return $request->user()->waterEntries()->findOrFail($id);
    }
}

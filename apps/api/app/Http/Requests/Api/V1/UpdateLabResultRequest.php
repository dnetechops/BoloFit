<?php

namespace App\Http\Requests\Api\V1;

use App\Models\LabResult;

/** PATCH /lab-results/{id}: any subset of the store fields. */
class UpdateLabResultRequest extends StoreLabResultRequest
{
    protected bool $partial = true;

    /** A unit change on its own is checked against the saved marker (the user's own row only). */
    protected function existingMarker(): ?string
    {
        return LabResult::where('user_id', $this->user()?->id)->whereKey((int) $this->route('id'))->value('marker');
    }
}

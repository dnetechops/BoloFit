<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Api\V1\AuthenticatedRequest;
use App\Http\Requests\Api\V1\DeleteAccountRequest;
use App\Http\Requests\Api\V1\UpdateProfileRequest;
use App\Http\Resources\Api\V1\AccountExportResource;
use App\Http\Resources\Api\V1\UserResource;
use App\Services\Account\AccountService;
use App\Services\Profile\ProfileService;
use Illuminate\Http\Response;

/** The signed-in user's own profile. There is no route to read another user. */
class MeController extends Controller
{
    public function show(AuthenticatedRequest $request): UserResource
    {
        return new UserResource($request->user());
    }

    public function update(UpdateProfileRequest $request, ProfileService $profiles): UserResource
    {
        return new UserResource($profiles->update($request->user(), $request->validated()));
    }

    /** Everything we hold about the user, as one JSON document. */
    public function export(AuthenticatedRequest $request, AccountService $accounts): AccountExportResource
    {
        return new AccountExportResource($accounts->export($request->user()));
    }

    /** Deletes the account and all its data. Needs the password again. */
    public function destroy(DeleteAccountRequest $request, AccountService $accounts): Response
    {
        $accounts->delete($request->user(), $request->validated('password'));

        return response()->noContent();
    }
}

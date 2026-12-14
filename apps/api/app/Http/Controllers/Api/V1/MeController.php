<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Api\V1\AuthenticatedRequest;
use App\Http\Requests\Api\V1\UpdateProfileRequest;
use App\Http\Resources\Api\V1\UserResource;
use App\Services\Profile\ProfileService;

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
}

<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Api\V1\AuthenticatedRequest;
use App\Http\Requests\Api\V1\LoginRequest;
use App\Http\Requests\Api\V1\RegisterRequest;
use App\Http\Resources\Api\V1\AuthTokenResource;
use App\Services\Auth\AuthService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Response;

class AuthController extends Controller
{
    public function __construct(private AuthService $auth) {}

    public function register(RegisterRequest $request): JsonResponse
    {
        $result = $this->auth->register($request->validated(), $request->input('device_name') ?? 'mobile');

        return (new AuthTokenResource($result))->response()->setStatusCode(201);
    }

    public function login(LoginRequest $request): AuthTokenResource
    {
        return new AuthTokenResource($this->auth->login(
            $request->string('email')->toString(),
            $request->string('password')->toString(),
            $request->input('device_name') ?? 'mobile',
        ));
    }

    public function logout(AuthenticatedRequest $request): Response
    {
        $this->auth->logout($request->user());

        return response()->noContent();
    }
}

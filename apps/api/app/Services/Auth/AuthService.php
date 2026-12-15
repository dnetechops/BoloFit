<?php

namespace App\Services\Auth;

use App\Models\User;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\ValidationException;
use Laravel\Sanctum\PersonalAccessToken;

/** Register, log in and log out mobile clients with Sanctum personal access tokens. */
class AuthService
{
    /**
     * @param  array{name: string, email: string, password: string, timezone: string}  $data
     * @return array{user: User, token: string}
     */
    public function register(array $data, string $deviceName): array
    {
        $user = User::create([
            'name' => $data['name'],
            'email' => mb_strtolower($data['email']),
            'password' => $data['password'],
            'timezone' => $data['timezone'],
        ])->refresh(); // load DB defaults (goals) into the response

        return ['user' => $user, 'token' => $this->issueToken($user, $deviceName)];
    }

    /**
     * @return array{user: User, token: string}
     *
     * @throws ValidationException on bad credentials (same message for unknown email and wrong password)
     */
    public function login(string $email, string $password, string $deviceName): array
    {
        $user = User::where('email', mb_strtolower($email))->first();

        if (! $user || ! Hash::check($password, $user->password)) {
            throw ValidationException::withMessages(['email' => __('auth.failed')]);
        }

        return ['user' => $user, 'token' => $this->issueToken($user, $deviceName)];
    }

    /** Revoke only the token used for this request (other devices stay logged in). */
    public function logout(User $user): void
    {
        $token = $user->currentAccessToken();

        if ($token instanceof PersonalAccessToken) {
            $token->delete();
        }
    }

    private function issueToken(User $user, string $deviceName): string
    {
        return $user->createToken($deviceName)->plainTextToken;
    }
}

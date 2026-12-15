<?php

namespace App\Exceptions;

use Illuminate\Http\JsonResponse;
use RuntimeException;

/** Lab results need the user's separate, explicit consent first (POST /health-profile/consent). */
class HealthConsentRequired extends RuntimeException
{
    public function __construct()
    {
        parent::__construct('Turn on your health profile first. It needs your consent.');
    }

    public function render(): JsonResponse
    {
        return response()->json(['message' => $this->getMessage(), 'code' => 'health_consent_required'], 403);
    }
}

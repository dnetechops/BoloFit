<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Api\V1\ConfirmVoiceLogRequest;
use App\Http\Requests\Api\V1\StoreVoiceLogRequest;
use App\Http\Resources\Api\V1\VoiceLogConfirmationResource;
use App\Http\Resources\Api\V1\VoiceLogResource;
use App\Models\VoiceLog;
use App\Services\Groq\GroqClient;
use App\Services\VoiceLog\TranscriptFilter;
use App\Services\VoiceLog\VoiceLogConfirmer;
use App\Services\VoiceLog\VoiceLogParser;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;

/**
 * Flow: POST /voice-logs (audio or text) -> draft for the confirmation card
 *       POST /voice-logs/{id}/confirm (possibly edited draft) -> saved records
 */
class VoiceLogController extends Controller
{
    public function store(StoreVoiceLogRequest $request, GroqClient $groq, VoiceLogParser $parser, TranscriptFilter $silence): JsonResponse
    {
        // Validation lives in StoreVoiceLogRequest (timezone aliases normalized, not rejected).
        $data = $request->validated();

        $user = $request->user();

        // Audio is transcribed and discarded — never stored (PHP deletes the temp upload after the request).
        if (isset($data['audio'])) {
            try {
                $transcript = $groq->transcribe($request->file('audio'), $data['language'] ?? null);
                if ($silence->heardNothing($transcript)) {
                    throw new \RuntimeException('Transcript empty or a known silence phrase.');
                }
            } catch (\Throwable $e) {
                // Recorded as a failed log (no transcript) so failure rates are measurable.
                $log = VoiceLog::create([
                    'user_id' => $user->id, 'source' => 'voice', 'timezone' => $data['timezone'],
                    'transcript' => '', 'status' => 'failed', 'error' => $e->getMessage(),
                ]);
                report($e);

                return response()->json([
                    'id' => $log->id,
                    'transcript' => '',
                    'message' => "Couldn't hear that. Try again closer to the mic, or type it.",
                ], 422);
            }
        } else {
            $transcript = $data['text'];
        }

        $schedule = $user->schedules()->where('active', true)
            ->get(['type', 'label', 'time', 'days'])->toArray();

        $log = VoiceLog::create([
            'user_id' => $user->id,
            'source' => isset($data['audio']) ? 'voice' : 'text',
            'timezone' => $data['timezone'],
            'transcript' => $transcript,
            'status' => 'parsing',
        ]);

        try {
            // M29: a log queued offline carries said_at, so "this morning" resolves against when it was said.
            $now = isset($data['said_at'])
                ? CarbonImmutable::parse($data['said_at'])->setTimezone($data['timezone'])
                : null;
            $draft = $parser->parse($transcript, $data['timezone'], $schedule, $now);
            $log->update(['parsed' => $draft, 'status' => 'draft']);
        } catch (\Throwable $e) {
            $log->update(['status' => 'failed', 'error' => $e->getMessage()]);
            report($e);

            return response()->json([
                'id' => $log->id,
                'transcript' => $transcript,
                'message' => 'Could not understand that. Please edit and retry.',
            ], 422);
        }

        return VoiceLogResource::make($log)->response()->setStatusCode(200); // a draft, nothing saved yet
    }

    public function confirm(ConfirmVoiceLogRequest $request, VoiceLog $voiceLog, VoiceLogConfirmer $confirmer): JsonResponse
    {
        abort_unless($voiceLog->user_id === $request->user()->id, 404);
        abort_unless($voiceLog->status === 'draft', 409, 'This log was already processed.');

        // Recomputes kcal, converts logged_at to UTC, then commits under a row lock (double-tap safe).
        $result = $confirmer->confirm($request->user(), $voiceLog, $request->draft());

        return VoiceLogConfirmationResource::make($result)->response()->setStatusCode(201);
    }
}

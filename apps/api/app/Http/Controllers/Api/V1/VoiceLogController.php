<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\VoiceLog;
use App\Services\Groq\GroqClient;
use App\Services\VoiceLog\VoiceLogCommitter;
use App\Services\VoiceLog\VoiceLogParser;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * Flow: POST /voice-logs (audio or text) -> draft for the confirmation card
 *       POST /voice-logs/{id}/confirm (possibly edited draft) -> saved records
 */
class VoiceLogController extends Controller
{
    public function store(Request $request, GroqClient $groq, VoiceLogParser $parser): JsonResponse
    {
        $data = $request->validate([
            'audio' => ['required_without:text', 'file', 'max:10240', 'mimetypes:audio/mp4,audio/x-m4a,audio/aac,audio/mpeg,audio/wav,audio/webm,audio/ogg'],
            'text' => ['required_without:audio', 'string', 'max:2000'],
            'timezone' => ['required', 'timezone'],
            'language' => ['nullable', 'string', 'size:2'],
        ]);

        $user = $request->user();

        // Audio is transcribed and discarded — never stored.
        $transcript = isset($data['audio'])
            ? $groq->transcribe($request->file('audio'), $data['language'] ?? null)
            : $data['text'];

        $schedule = $user->schedules()->where('active', true)
            ->get(['type', 'label', 'time', 'days'])->toArray();

        $log = VoiceLog::create([
            'user_id' => $user->id,
            'source' => isset($data['audio']) ? 'voice' : 'text',
            'transcript' => $transcript,
            'status' => 'parsing',
        ]);

        try {
            $draft = $parser->parse($transcript, $data['timezone'], $schedule);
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

        return response()->json([
            'id' => $log->id,
            'transcript' => $transcript,
            'draft' => $draft,
        ]);
    }

    public function confirm(Request $request, VoiceLog $voiceLog, VoiceLogCommitter $committer): JsonResponse
    {
        abort_unless($voiceLog->user_id === $request->user()->id, 404);
        abort_unless($voiceLog->status === 'draft', 409, 'Already processed.');

        $data = $request->validate([
            'draft' => ['required', 'array'],
            'draft.entries' => ['present', 'array'],
            'draft.entries.*.type' => ['required', 'in:meal,exercise,water,sleep'],
            'draft.schedule_changes' => ['present', 'array'],
        ]);

        $saved = $committer->commit($request->user(), $voiceLog, $data['draft']);

        return response()->json($saved, 201);
    }
}

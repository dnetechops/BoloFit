<?php

namespace App\Services\Groq;

use Illuminate\Http\Client\PendingRequest;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Http;
use RuntimeException;

/**
 * Thin wrapper over Groq's OpenAI-compatible API.
 * The API key lives ONLY on the server. The mobile app never calls Groq directly.
 */
class GroqClient
{
    private function http(): PendingRequest
    {
        $key = config('groq.api_key');
        if (! $key) {
            throw new RuntimeException('GROQ_API_KEY is not set.');
        }

        return Http::baseUrl(config('groq.base_url'))
            ->withToken($key)
            ->timeout(config('groq.timeout'))
            ->retry(2, 500, throw: false);
    }

    /** Speech to text. Returns the transcript. */
    public function transcribe(UploadedFile $audio, ?string $language = null): string
    {
        $payload = [
            'model' => config('groq.stt_model'),
            'prompt' => config('groq.stt_prompt'),
            'response_format' => 'json',
            'temperature' => 0,
        ];
        if ($language) {
            $payload['language'] = $language;
        }

        $res = $this->http()
            ->attach('file', fopen($audio->getRealPath(), 'r'), $audio->getClientOriginalName() ?: 'audio.m4a')
            ->post('/audio/transcriptions', $payload);

        if (! $res->successful()) {
            throw new RuntimeException('Groq transcription failed: '.$res->status().' '.$res->body());
        }

        return trim((string) $res->json('text'));
    }

    /**
     * Chat completion constrained to a JSON schema (Structured Outputs, strict).
     * Returns the decoded object.
     */
    public function structured(array $messages, string $schemaName, array $schema): array
    {
        $res = $this->http()->post('/chat/completions', [
            'model' => config('groq.parse_model'),
            'temperature' => 0,
            'messages' => $messages,
            'response_format' => [
                'type' => 'json_schema',
                'json_schema' => [
                    'name' => $schemaName,
                    'strict' => true,
                    'schema' => $schema,
                ],
            ],
        ]);

        if (! $res->successful()) {
            throw new RuntimeException('Groq parse failed: '.$res->status().' '.$res->body());
        }

        $content = $res->json('choices.0.message.content');
        $decoded = json_decode((string) $content, true);

        if (! is_array($decoded)) {
            throw new RuntimeException('Groq returned non-JSON content.');
        }

        return $decoded;
    }
}

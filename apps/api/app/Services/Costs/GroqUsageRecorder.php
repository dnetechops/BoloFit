<?php

namespace App\Services\Costs;

use App\Models\GroqCall;
use Illuminate\Http\Client\Events\ResponseReceived;
use Illuminate\Support\Facades\Log;
use Psr\Http\Message\StreamInterface;
use Throwable;

/**
 * Listens to every outgoing HTTP response and records the ones from Groq (M33) or the OpenAI backup (M34), so the cost per log
 * comes from real usage. GroqClient is not touched and no extra calls are made.
 *
 * Stored: kind, model, HTTP status, token counts, audio seconds, time taken. Never the transcript,
 * the prompt, the reply or the user. Recording can never break a log: failures are swallowed.
 */
class GroqUsageRecorder
{
    /** Bitrate of the app's recordings (VoiceRecorder: AAC 64 kbps), used to estimate audio length. */
    public const AUDIO_BITS_PER_SECOND = 64_000;

    public function handle(ResponseReceived $event): void
    {
        try {
            $url = $event->request->url();
            $provider = $this->provider($url);
            if ($provider === null) {
                return;
            }
            $kind = match (true) {
                str_ends_with($url, '/audio/transcriptions') => 'stt',
                str_ends_with($url, '/chat/completions') => 'parse',
                default => null,
            };
            if ($kind === null) {
                return;
            }

            $usage = $kind === 'parse' ? (array) ($event->response->json('usage') ?? []) : [];
            $seconds = $kind === 'stt' ? $this->audioSeconds($event) : null;
            $ms = $event->response->transferStats?->getTransferTime();

            GroqCall::create([
                'provider' => $provider,
                'kind' => $kind,
                'source' => app()->runningInConsole() && ! app()->runningUnitTests() ? 'console' : 'app',
                'model' => $this->model($event),
                'status' => $event->response->status(),
                'prompt_tokens' => isset($usage['prompt_tokens']) ? (int) $usage['prompt_tokens'] : null,
                'completion_tokens' => isset($usage['completion_tokens']) ? (int) $usage['completion_tokens'] : null,
                'audio_seconds' => $seconds,
                'duration_ms' => $ms === null ? null : (int) round($ms * 1000),
            ]);
        } catch (Throwable $e) {
            Log::warning('Could not record Groq usage', ['error' => $e::class]);
        }
    }

    /** groq or openai (M34 backup), by base URL; null for any other host. */
    private function provider(string $url): ?string
    {
        foreach (['groq' => config('groq.base_url'), 'openai' => config('llm.openai.base_url')] as $name => $base) {
            $base = rtrim((string) $base, '/');
            if ($base !== '' && str_starts_with($url, $base.'/')) {
                return $name;
            }
        }

        return null;
    }

    private function model(ResponseReceived $event): ?string
    {
        $data = $event->request->data();
        if (isset($data['model']) && is_string($data['model'])) {
            return $data['model'];
        }
        foreach ($data as $part) { // multipart: [['name' => 'model', 'contents' => ...], ...]
            if (is_array($part) && ($part['name'] ?? null) === 'model') {
                return (string) $part['contents'];
            }
        }

        return null;
    }

    /** Audio length from the uploaded file's size. An estimate: other bitrates would differ. */
    private function audioSeconds(ResponseReceived $event): ?float
    {
        $bytes = 0;
        foreach ($event->request->data() as $part) {
            if (is_array($part) && ($part['name'] ?? null) === 'file') {
                $c = $part['contents'] ?? null;
                $bytes = match (true) {
                    is_string($c) => strlen($c),
                    is_resource($c) => (int) (fstat($c)['size'] ?? 0),
                    $c instanceof StreamInterface => (int) $c->getSize(),
                    default => 0,
                };
            }
        }
        if ($bytes === 0) {
            $bytes = (int) $event->request->toPsrRequest()->getBody()->getSize();
        }

        return $bytes > 0 ? round($bytes * 8 / self::AUDIO_BITS_PER_SECOND, 2) : null;
    }
}

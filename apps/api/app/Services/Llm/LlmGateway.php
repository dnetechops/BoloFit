<?php

namespace App\Services\Llm;

use App\Services\Groq\GroqClient;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\Client\PendingRequest;
use Illuminate\Http\Client\RequestException;
use Illuminate\Http\Client\Response;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use RuntimeException;

/**
 * GroqClient with a key pool and a backup provider (M34). Bound in the container in place of
 * GroqClient (AppServiceProvider), so VoiceLogParser and VoiceLogController get it unchanged.
 * Same requests as GroqClient (both APIs are OpenAI-compatible), tried provider by provider:
 * 401/403/429, server errors and timeouts move on to the next; any other 4xx is our request's
 * fault and fails at once. Nothing said by the user is logged.
 */
class LlmGateway extends GroqClient
{
    /** Answers that mean "this provider or key, not this request". */
    private const FAIL_OVER = [401, 403, 429];

    public function __construct(private LlmProviders $providers) {}

    public function transcribe(UploadedFile $audio, ?string $language = null): string
    {
        $res = $this->send('transcription', function (PendingRequest $http, LlmProvider $p) use ($audio, $language) {
            $payload = [
                'model' => $p->sttModel,
                'prompt' => config('groq.stt_prompt'),
                'response_format' => 'json',
                'temperature' => 0,
            ];
            if ($language) {
                $payload['language'] = $language;
            }

            return $http->attach('file', fopen($audio->getRealPath(), 'r'), $audio->getClientOriginalName() ?: 'audio.m4a')
                ->post('/audio/transcriptions', $payload);
        });

        return trim((string) $res->json('text'));
    }

    public function structured(array $messages, string $schemaName, array $schema): array
    {
        $res = $this->send('parse', fn (PendingRequest $http, LlmProvider $p) => $http->post('/chat/completions', [
            'model' => $p->parseModel,
            'temperature' => 0,
            'messages' => $messages,
            'response_format' => [
                'type' => 'json_schema',
                'json_schema' => ['name' => $schemaName, 'strict' => true, 'schema' => $schema],
            ],
        ] + $this->reasoning($p)));

        $decoded = json_decode((string) $res->json('choices.0.message.content'), true);
        if (! is_array($decoded)) {
            throw new RuntimeException('Groq returned non-JSON content.');
        }

        return $decoded;
    }

    /** @param callable(PendingRequest, LlmProvider): Response $call */
    private function send(string $what, callable $call): Response
    {
        $providers = $this->providers->inOrder();
        if ($providers === []) {
            throw new RuntimeException('GROQ_API_KEY is not set.');
        }

        $last = 'no answer';
        foreach ($providers as $i => $p) {
            $more = $i < count($providers) - 1;
            try {
                $res = $call($this->http($p, $more), $p);
            } catch (ConnectionException) {
                $this->providers->rest($p, null);
                $last = 'no answer';
                $this->note($what, $p, $last, $more);

                continue;
            }
            if ($res->successful()) {
                return $res;
            }
            $last = $res->status().' '.$res->body();
            if (! in_array($res->status(), self::FAIL_OVER, true) && ! $res->serverError()) {
                break; // a bad request is bad everywhere
            }
            $this->providers->rest($p, $res);
            $this->note($what, $p, (string) $res->status(), $more);
        }

        throw new RuntimeException('Groq '.$what.' failed: '.$last);
    }

    /** M35: reasoning effort for Groq's gpt-oss models only, when configured. */
    private function reasoning(LlmProvider $p): array
    {
        $effort = config('llm.groq_reasoning_effort');

        return $p->name === 'groq' && $effort && str_starts_with($p->parseModel, 'openai/gpt-oss')
            ? ['reasoning_effort' => (string) $effort] : [];
    }

    private function http(LlmProvider $p, bool $hasBackup): PendingRequest
    {
        // Same retries as GroqClient for blips, but a limit or a rejected key moves on at once.
        return Http::baseUrl($p->baseUrl)
            ->withToken($p->apiKey)
            ->timeout($p->timeout)
            ->retry(2, 500, function ($e) use ($hasBackup) {
                $status = $e instanceof RequestException ? $e->response->status() : null;

                return ! ($hasBackup && in_array($status, self::FAIL_OVER, true));
            }, throw: false);
    }

    private function note(string $what, LlmProvider $p, string $status, bool $more): void
    {
        Log::warning('AI provider failed', ['call' => $what, 'provider' => $p->label(), 'status' => $status, 'next' => $more]);
    }
}

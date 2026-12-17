<?php

namespace App\Services\Llm;

use Illuminate\Http\Client\Response;
use Illuminate\Support\Facades\Cache;

/**
 * The providers to try, in order, from config (read at call time). Groq keys first, then OpenAI.
 * Providers resting after a failure go to the back of the line rather than out of it, so a log is
 * never refused just because every provider failed a minute ago.
 */
class LlmProviders
{
    /** @return list<LlmProvider> */
    public function all(): array
    {
        $out = [];
        $keys = array_values(array_unique(array_filter([config('groq.api_key'), ...(array) config('llm.groq_extra_keys', [])])));
        foreach ($keys as $i => $key) {
            $out[] = new LlmProvider('groq', $i, (string) config('groq.base_url'), (string) $key,
                (string) config('groq.stt_model'), (string) config('groq.parse_model'), (int) config('groq.timeout'));
        }
        if ($key = config('llm.openai.api_key')) {
            $out[] = new LlmProvider('openai', 0, (string) config('llm.openai.base_url'), (string) $key,
                (string) config('llm.openai.stt_model'), (string) config('llm.openai.parse_model'), (int) config('llm.openai.timeout'));
        }

        return $out;
    }

    /** @return list<LlmProvider> ready ones first, resting ones last, each group in config order. */
    public function inOrder(): array
    {
        $ready = $resting = [];
        foreach ($this->all() as $p) {
            if (Cache::has($p->restKey())) {
                $resting[] = $p;
            } else {
                $ready[] = $p;
            }
        }

        return [...$ready, ...$resting];
    }

    /** Rest a provider after a failed answer (null = no answer at all). */
    public function rest(LlmProvider $p, ?Response $res): void
    {
        $status = $res?->status();
        $base = match (true) {
            $status === 429 => (int) config('llm.rest_seconds.rate_limited', 60),
            $status === 401 || $status === 403 => (int) config('llm.rest_seconds.rejected_key', 600),
            default => (int) config('llm.rest_seconds.server_error', 30),
        };
        $retryAfter = $res?->header('Retry-After');
        $seconds = is_numeric($retryAfter) ? (int) ceil((float) $retryAfter) : $base;
        Cache::put($p->restKey(), true, max(1, min(3600, $seconds)));
    }
}

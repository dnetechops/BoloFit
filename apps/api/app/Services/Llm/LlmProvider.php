<?php

namespace App\Services\Llm;

/** One provider + key the gateway can call. The key never leaves the server and is never logged. */
final readonly class LlmProvider
{
    public function __construct(
        public string $name,      // groq | openai
        public int $slot,         // which key of that provider (0 = first)
        public string $baseUrl,
        public string $apiKey,
        public string $sttModel,
        public string $parseModel,
        public int $timeout,
    ) {}

    /** Cache key for this provider's rest period. Hash, so the API key itself is never stored. */
    public function restKey(): string
    {
        return 'llm:rest:'.$this->name.':'.substr(hash('sha256', $this->apiKey), 0, 16);
    }

    public function label(): string
    {
        return $this->name.'#'.($this->slot + 1);
    }
}

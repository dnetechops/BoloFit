<?php

/*
 * Which AI providers serve speech-to-text and parsing, in order (M34). LlmGateway tries each in turn:
 * every Groq key first (GROQ_API_KEY, then GROQ_API_KEYS), then OpenAI if OPENAI_API_KEY is set.
 * A provider that answers 401/403/429 or a server error rests for a while and the next one is tried.
 * config/groq.php stays the source of truth for Groq's models and URL.
 */
return [
    // Extra Groq keys, comma separated. Use keys of ONE paid Groq organisation: spreading free
    // accounts to dodge limits breaks Groq's terms.
    'groq_extra_keys' => array_values(array_filter(array_map('trim', explode(',', (string) env('GROQ_API_KEYS', ''))))),

    // M35: gpt-oss on Groq reasons before answering, and those hidden tokens are billed as output.
    // low | medium | high; unset = Groq's default. Set only after `voicelog:eval` passes with it.
    'groq_reasoning_effort' => env('GROQ_REASONING_EFFORT'),

    // Backup provider. Off unless OPENAI_API_KEY is set. Paid; listed in the privacy policy.
    'openai' => [
        'api_key' => env('OPENAI_API_KEY'),
        'base_url' => env('OPENAI_BASE_URL', 'https://api.openai.com/v1'),
        'stt_model' => env('OPENAI_STT_MODEL', 'whisper-1'),
        // Must support Structured Outputs with strict: true.
        'parse_model' => env('OPENAI_PARSE_MODEL', 'gpt-4o-mini'),
        'timeout' => (int) env('OPENAI_TIMEOUT', 20),
    ],

    // How long a provider rests after failing, in seconds (a Retry-After header wins, up to an hour).
    'rest_seconds' => [
        'rate_limited' => (int) env('LLM_REST_RATE_LIMITED', 60),
        'rejected_key' => (int) env('LLM_REST_REJECTED_KEY', 600),
        'server_error' => (int) env('LLM_REST_SERVER_ERROR', 30),
    ],

    // Groq tokens we may use per calendar month (UTC), e.g. the free allowance. Admin warns at alert_at.
    // 0 = no budget. Alert only: routing follows Groq's real answers (429), not this number.
    'groq_monthly_tokens' => (int) env('LLM_GROQ_MONTHLY_TOKENS', 500000),
    'alert_at' => (float) env('LLM_BUDGET_ALERT_AT', 0.8),
];

<?php

return [
    'api_key' => env('GROQ_API_KEY'),
    'base_url' => env('GROQ_BASE_URL', 'https://api.groq.com/openai/v1'),

    // Speech to text. Multilingual model (handles Hinglish). Do NOT use distil-whisper (English only).
    'stt_model' => env('GROQ_STT_MODEL', 'whisper-large-v3-turbo'),

    // Must be a model that supports Structured Outputs with strict: true.
    // Check https://console.groq.com/docs/structured-outputs#supported-models before changing.
    'parse_model' => env('GROQ_PARSE_MODEL', 'openai/gpt-oss-120b'),

    // Vocabulary hint for Whisper — improves Indian food / gym term accuracy.
    'stt_prompt' => env('GROQ_STT_PROMPT', 'Food and workout log. roti, chapati, dal, poha, upma, idli, dosa, sambar, paneer, rajma, chole, khichdi, paratha, lassi, chai, biryani, raita. squats, deadlift, bench press, push-ups, plank, reps, sets, kg.'),

    // Single source of truth for the contract (monorepo). Docker build copies packages/contracts in.
    'schema_path' => env('VOICE_LOG_SCHEMA_PATH', base_path('../../packages/contracts/voice-log.schema.json')),

    'timeout' => (int) env('GROQ_TIMEOUT', 20),
];

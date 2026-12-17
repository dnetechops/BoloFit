<?php

/*
 * Groq list prices in USD, for the cost-per-log estimate (M33). Not fetched live: CHECK
 * https://groq.com/pricing and set the GROQ_PRICE_* values in .env when they change.
 * Defaults are Groq's published on-demand prices as last known to us; treat them as a starting point.
 */
return [
    'groq' => [
        // Speech to text: per hour of audio, with a minimum billed length per request.
        'stt_per_hour' => (float) env('GROQ_PRICE_STT_PER_HOUR', 0.04),
        'stt_min_seconds' => (float) env('GROQ_PRICE_STT_MIN_SECONDS', 10),
        // Parsing (chat completions): per million tokens.
        'parse_input_per_m' => (float) env('GROQ_PRICE_PARSE_INPUT_PER_M', 0.15),
        'parse_output_per_m' => (float) env('GROQ_PRICE_PARSE_OUTPUT_PER_M', 0.75),
        'prices_as_of' => env('GROQ_PRICES_AS_OF', 'unverified default'),
    ],
];

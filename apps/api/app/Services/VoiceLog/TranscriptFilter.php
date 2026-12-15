<?php

namespace App\Services\VoiceLog;

/**
 * Whisper returns text even for silence or noise, usually one of a few stock phrases
 * learnt from subtitles ("Thank you.", "Thanks for watching!"). Treat those as "heard nothing"
 * so we don't spend a parse call and show the user an empty card.
 */
class TranscriptFilter
{
    private const SILENCE = [
        '', 'thank you', 'thanks', 'thank you very much', 'thanks for watching',
        'thank you for watching', 'you', 'bye', 'okay', 'ok', 'hmm', 'uh', 'um',
        'subtitles by the amaraorg community',
    ];

    public function heardNothing(string $transcript): bool
    {
        $t = mb_strtolower(trim($transcript));
        $t = trim(preg_replace('/[^\p{L}\p{N}\s]+/u', '', $t) ?? '');
        $t = preg_replace('/\s+/u', ' ', $t) ?? $t;

        return in_array($t, self::SILENCE, true);
    }
}

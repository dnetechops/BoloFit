<?php

namespace App\Http\Requests\Api\V1;

use App\Rules\IanaTimezone;
use App\Services\Timezone\TimezoneNormalizer;
use Illuminate\Foundation\Http\FormRequest;

/** POST /voice-logs: audio (M4) or text, plus the device timezone used to resolve "this morning". */
class StoreVoiceLogRequest extends FormRequest
{
    public const AUDIO_TYPES = [
        'audio/mp4', 'audio/x-m4a', 'audio/m4a', 'video/mp4', 'audio/aac', 'audio/x-hx-aac-adts',
        'audio/mpeg', 'audio/wav', 'audio/x-wav', 'audio/vnd.wave', 'audio/webm', 'video/webm', 'audio/ogg',
    ];

    public function authorize(): bool
    {
        return $this->user() !== null;
    }

    protected function prepareForValidation(): void
    {
        if (is_string($this->input('text'))) {
            $this->merge(['text' => trim($this->input('text'))]);
        }
        if ($this->has('timezone')) {
            $this->merge(['timezone' => app(TimezoneNormalizer::class)->normalize($this->input('timezone'))]);
        }
    }

    /** @return array<string, mixed> */
    public function rules(): array
    {
        return [
            // Sniffed from the bytes, not the client's header. Android's AAC-in-MP4 (brand "isom")
            // sniffs as video/mp4 and WAV as audio/x-wav, so both are listed. 10 MB covers ~20 min at 64 kbps;
            // the app stops at 60 s.
            'audio' => ['required_without:text', 'file', 'max:10240', 'mimetypes:'.implode(',', self::AUDIO_TYPES)],
            'text' => ['required_without:audio', 'string', 'min:2', 'max:2000'],
            // Laravel's `timezone` rule rejects aliases phones still report (Asia/Calcutta): normalize + IanaTimezone.
            'timezone' => ['required', 'string', new IanaTimezone],
            'language' => ['nullable', 'string', 'size:2'],
            // When the user said it (a log queued offline, M29). ISO 8601; up to 7 days old, a few minutes of clock skew.
            'said_at' => ['nullable', 'date', 'after_or_equal:-7 days', 'before_or_equal:+5 minutes'],
        ];
    }
}

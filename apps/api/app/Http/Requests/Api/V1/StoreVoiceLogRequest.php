<?php

namespace App\Http\Requests\Api\V1;

use App\Rules\IanaTimezone;
use App\Services\Timezone\TimezoneNormalizer;
use Illuminate\Foundation\Http\FormRequest;

/** POST /voice-logs: audio (M4) or text, plus the device timezone used to resolve "this morning". */
class StoreVoiceLogRequest extends FormRequest
{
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
            'audio' => ['required_without:text', 'file', 'max:10240', 'mimetypes:audio/mp4,audio/x-m4a,audio/aac,audio/mpeg,audio/wav,audio/webm,audio/ogg'],
            'text' => ['required_without:audio', 'string', 'min:2', 'max:2000'],
            // Laravel's `timezone` rule rejects aliases phones still report (Asia/Calcutta): normalize + IanaTimezone.
            'timezone' => ['required', 'string', new IanaTimezone],
            'language' => ['nullable', 'string', 'size:2'],
        ];
    }
}

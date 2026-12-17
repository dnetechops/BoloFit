<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

/** One AI API call (Groq, or the OpenAI backup since M34): kind, model, tokens or audio seconds. Nothing about who or what was said. */
class GroqCall extends Model
{
    public const UPDATED_AT = null;

    protected $fillable = ['provider', 'kind', 'source', 'model', 'status', 'prompt_tokens', 'completion_tokens', 'audio_seconds', 'duration_ms'];

    protected function casts(): array
    {
        return [
            'status' => 'integer',
            'prompt_tokens' => 'integer',
            'completion_tokens' => 'integer',
            'audio_seconds' => 'float',
            'duration_ms' => 'integer',
            'created_at' => 'datetime',
        ];
    }
}

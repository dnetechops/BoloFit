<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * One row per Groq API call, for cost per log (M33). Counts only: no user, no transcript, no
 * prompt or reply text, so it holds nothing personal.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('groq_calls', function (Blueprint $t) {
            $t->id();
            $t->string('kind', 10);                         // stt | parse
            $t->string('source', 10);                       // app (HTTP request) | console (eval, jobs)
            $t->string('model', 80)->nullable();
            $t->unsignedSmallInteger('status');             // HTTP status from Groq
            $t->unsignedInteger('prompt_tokens')->nullable();
            $t->unsignedInteger('completion_tokens')->nullable();
            $t->decimal('audio_seconds', 7, 2)->nullable(); // estimated from the upload size
            $t->unsignedInteger('duration_ms')->nullable();
            $t->timestamp('created_at')->useCurrent()->index();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('groq_calls');
    }
};

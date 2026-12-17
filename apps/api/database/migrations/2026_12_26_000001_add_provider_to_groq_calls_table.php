<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/** M34: calls can now go to a backup provider. Still no user and no content. */
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('groq_calls', function (Blueprint $t) {
            $t->string('provider', 10)->default('groq')->after('id');
            $t->index(['provider', 'created_at']);
        });
    }

    public function down(): void
    {
        Schema::table('groq_calls', function (Blueprint $t) {
            $t->dropIndex(['provider', 'created_at']);
            $t->dropColumn('provider');
        });
    }
};

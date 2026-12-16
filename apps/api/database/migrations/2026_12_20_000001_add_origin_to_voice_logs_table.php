<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Where a draft came from when it was not the user's own words: "repeat" = a tapped usual meal
 * (M19, no Groq call). Null = voice or text parsed by Groq. Lets admin count how often chips are used.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('voice_logs', function (Blueprint $t) {
            $t->string('origin', 20)->nullable()->after('source');
        });
    }

    public function down(): void
    {
        Schema::table('voice_logs', function (Blueprint $t) {
            $t->dropColumn('origin');
        });
    }
};

<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * The parser resolves "this morning" to a LOCAL time in the device timezone sent with the log.
 * Confirm needs that same zone to store logged_at as UTC, so keep it with the log.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('voice_logs', function (Blueprint $t) {
            $t->string('timezone', 64)->nullable()->after('source');
        });
    }

    public function down(): void
    {
        Schema::table('voice_logs', function (Blueprint $t) {
            $t->dropColumn('timezone');
        });
    }
};

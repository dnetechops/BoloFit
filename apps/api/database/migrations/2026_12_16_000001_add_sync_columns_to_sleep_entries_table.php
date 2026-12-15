<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Sleep from HealthKit / Health Connect: keep when the night started and the
 * source's id, so re-sending the same night updates it instead of duplicating it
 * (same pattern as exercise_entries). NULL external_id rows (manual/voice) never clash.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('sleep_entries', function (Blueprint $t) {
            $t->dateTime('started_at')->nullable()->after('hours');
            $t->string('external_id')->nullable()->after('source');
            $t->unique(['user_id', 'source', 'external_id']);
        });
    }

    public function down(): void
    {
        Schema::table('sleep_entries', function (Blueprint $t) {
            $t->dropUnique(['user_id', 'source', 'external_id']);
            $t->dropColumn(['started_at', 'external_id']);
        });
    }
};

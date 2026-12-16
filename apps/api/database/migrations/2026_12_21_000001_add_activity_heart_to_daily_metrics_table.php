<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * M20: more of what the phone records, per local day and source. All nullable: a phone
 * without a watch has no heart data, and a user can deny any single permission.
 * hrv_ms is SDNN on HealthKit and RMSSD on Health Connect (the source says which).
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('daily_metrics', function (Blueprint $t) {
            $t->decimal('distance_km', 6, 2)->nullable()->after('active_kcal');
            $t->unsignedSmallInteger('floors')->nullable()->after('distance_km');
            $t->unsignedSmallInteger('avg_hr')->nullable()->after('resting_hr');
            $t->decimal('hrv_ms', 5, 1)->nullable()->after('avg_hr');
        });
    }

    public function down(): void
    {
        Schema::table('daily_metrics', function (Blueprint $t) {
            $t->dropColumn(['distance_km', 'floors', 'avg_hr', 'hrv_ms']);
        });
    }
};

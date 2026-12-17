<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('users', function (Blueprint $t) {
            // null = use the estimate (CalorieTarget); a number = the user's own goal.
            $t->unsignedSmallInteger('daily_kcal_goal')->nullable()->after('daily_step_goal');
            $t->string('activity_level', 16)->nullable()->after('daily_kcal_goal');
        });
    }

    public function down(): void
    {
        Schema::table('users', function (Blueprint $t) {
            $t->dropColumn(['daily_kcal_goal', 'activity_level']);
        });
    }
};

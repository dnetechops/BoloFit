<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('users', function (Blueprint $t) {
            $t->string('timezone', 64)->default('UTC')->after('password');
            $t->decimal('height_cm', 5, 1)->nullable()->after('timezone');
            $t->decimal('weight_kg', 5, 1)->nullable()->after('height_cm');
            $t->date('date_of_birth')->nullable()->after('weight_kg');
            $t->string('sex', 16)->nullable()->after('date_of_birth'); // female | male | other
            $t->unsignedInteger('daily_water_goal_ml')->default(2500)->after('sex');
            $t->unsignedInteger('daily_step_goal')->default(8000)->after('daily_water_goal_ml');
        });
    }

    public function down(): void
    {
        Schema::table('users', function (Blueprint $t) {
            $t->dropColumn(['timezone', 'height_cm', 'weight_kg', 'date_of_birth', 'sex', 'daily_water_goal_ml', 'daily_step_goal']);
        });
    }
};

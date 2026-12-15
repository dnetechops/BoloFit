<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('voice_logs', function (Blueprint $t) {
            $t->id();
            $t->foreignId('user_id')->constrained()->cascadeOnDelete();
            $t->enum('source', ['voice', 'text']);
            $t->text('transcript');
            $t->json('parsed')->nullable();     // LLM draft (for prompt tuning / evals)
            $t->json('confirmed')->nullable();  // what the user actually saved
            $t->enum('status', ['parsing', 'draft', 'confirmed', 'failed', 'discarded']);
            $t->text('error')->nullable();
            $t->timestamps();
            $t->index(['user_id', 'created_at']);
        });

        Schema::create('foods', function (Blueprint $t) {
            $t->id();
            $t->string('name')->unique();        // canonical lowercase
            $t->json('aliases')->nullable();     // ["chapati","phulka"]
            $t->decimal('kcal_per_100', 7, 2)->nullable();
            $t->decimal('kcal_per_serving', 7, 2)->nullable();
            $t->string('serving_unit')->nullable(); // piece, bowl, plate, cup
            $t->decimal('protein_g', 6, 2)->nullable();
            $t->decimal('carbs_g', 6, 2)->nullable();
            $t->decimal('fat_g', 6, 2)->nullable();
            $t->string('source');                // ifct | usda | off | manual
            $t->timestamps();
        });

        Schema::create('meal_entries', function (Blueprint $t) {
            $t->id();
            $t->foreignId('user_id')->constrained()->cascadeOnDelete();
            $t->foreignId('voice_log_id')->nullable()->constrained()->nullOnDelete();
            $t->enum('meal_slot', ['breakfast', 'lunch', 'dinner', 'snack']);
            $t->dateTime('logged_at');
            $t->decimal('kcal_total', 7, 1)->nullable();
            $t->boolean('kcal_incomplete')->default(false);
            $t->timestamps();
            $t->index(['user_id', 'logged_at']);
        });

        Schema::create('meal_items', function (Blueprint $t) {
            $t->id();
            $t->foreignId('meal_entry_id')->constrained()->cascadeOnDelete();
            $t->foreignId('food_id')->nullable()->constrained('foods')->nullOnDelete(); // 'food' is uncountable: name the table
            $t->string('name');
            $t->decimal('qty', 7, 2)->nullable();
            $t->string('unit')->nullable();
            $t->decimal('kcal', 7, 1)->nullable();
            $t->timestamps();
        });

        Schema::create('exercises', function (Blueprint $t) {
            $t->id();
            $t->string('slug')->unique();        // from free-exercise-db id
            $t->string('name');
            $t->json('aliases')->nullable();
            $t->string('category')->nullable();
            $t->string('level')->nullable();
            $t->string('equipment')->nullable();
            $t->json('primary_muscles')->nullable();
            $t->json('secondary_muscles')->nullable();
            $t->json('instructions')->nullable();
            $t->json('images')->nullable();      // paths on OUR storage/CDN
            $t->decimal('met', 4, 1)->nullable(); // for kcal burn estimate
            $t->timestamps();
        });

        Schema::create('exercise_entries', function (Blueprint $t) {
            $t->id();
            $t->foreignId('user_id')->constrained()->cascadeOnDelete();
            $t->foreignId('voice_log_id')->nullable()->constrained()->nullOnDelete();
            $t->foreignId('exercise_id')->nullable()->constrained()->nullOnDelete();
            $t->string('name');
            $t->dateTime('logged_at');
            $t->decimal('duration_min', 6, 1)->nullable();
            $t->decimal('distance_km', 6, 2)->nullable();
            $t->unsignedSmallInteger('sets')->nullable();
            $t->unsignedSmallInteger('reps')->nullable();
            $t->decimal('weight_kg', 6, 2)->nullable();
            $t->string('source')->default('manual'); // manual | voice | healthkit | health_connect
            $t->string('external_id')->nullable();   // dedupe synced workouts
            $t->timestamps();
            $t->index(['user_id', 'logged_at']);
            $t->unique(['user_id', 'source', 'external_id']);
        });

        Schema::create('water_entries', function (Blueprint $t) {
            $t->id();
            $t->foreignId('user_id')->constrained()->cascadeOnDelete();
            $t->foreignId('voice_log_id')->nullable()->constrained()->nullOnDelete();
            $t->unsignedInteger('ml');
            $t->dateTime('logged_at');
            $t->timestamps();
            $t->index(['user_id', 'logged_at']);
        });

        Schema::create('sleep_entries', function (Blueprint $t) {
            $t->id();
            $t->foreignId('user_id')->constrained()->cascadeOnDelete();
            $t->foreignId('voice_log_id')->nullable()->constrained()->nullOnDelete();
            $t->decimal('hours', 4, 2);
            $t->dateTime('logged_at');
            $t->string('source')->default('manual');
            $t->timestamps();
            $t->index(['user_id', 'logged_at']);
        });

        Schema::create('schedules', function (Blueprint $t) {
            $t->id();
            $t->foreignId('user_id')->constrained()->cascadeOnDelete();
            $t->enum('type', ['meal', 'gym', 'exercise', 'water', 'sleep', 'custom']);
            $t->string('label');
            $t->time('time')->nullable();
            $t->json('days');                    // ["mon","tue",...]
            $t->boolean('active')->default(true);
            $t->timestamps();
            $t->index(['user_id', 'active']);
        });

        // Daily aggregates pulled from HealthKit / Health Connect.
        Schema::create('daily_metrics', function (Blueprint $t) {
            $t->id();
            $t->foreignId('user_id')->constrained()->cascadeOnDelete();
            $t->date('day');
            $t->unsignedInteger('steps')->nullable();
            $t->decimal('active_kcal', 7, 1)->nullable();
            $t->unsignedSmallInteger('resting_hr')->nullable();
            $t->string('source');                // healthkit | health_connect
            $t->timestamps();
            $t->unique(['user_id', 'day', 'source']);
        });
    }

    public function down(): void
    {
        foreach (['daily_metrics', 'schedules', 'sleep_entries', 'water_entries', 'exercise_entries',
            'exercises', 'meal_items', 'meal_entries', 'foods', 'voice_logs'] as $table) {
            Schema::dropIfExists($table);
        }
    }
};

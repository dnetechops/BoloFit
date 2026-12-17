<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * M26: calories a user typed for a food the shared foods table does not know. Private to that user:
 * used only to match their own logs, never by anyone else. One value per name and unit.
 * `unit` is '' for "one serving" (a unique index needs a value, not NULL).
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('own_foods', function (Blueprint $t) {
            $t->id();
            $t->foreignId('user_id')->constrained()->cascadeOnDelete();
            $t->string('name', 80);          // lowercase, as the user wrote it
            $t->string('name_key', 80);      // FoodSearch::key(), so "dosas" = "dosa"
            $t->string('unit', 20)->default('');
            $t->decimal('kcal', 7, 1);       // per 1 unit; per 100 for g / ml
            $t->timestamps();
            $t->unique(['user_id', 'name_key', 'unit']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('own_foods');
    }
};

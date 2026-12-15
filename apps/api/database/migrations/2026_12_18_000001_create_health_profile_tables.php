<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * Health profile (M10): body measurements over time, lab results, and the separate,
 * explicit consent lab results need (DPDP India, PIPEDA / Quebec Law 25, Washington MHMDA).
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('body_measurements', function (Blueprint $t) {
            $t->id();
            $t->foreignId('user_id')->constrained()->cascadeOnDelete();
            $t->string('kind', 16);                 // weight (kg) | waist (cm)
            $t->decimal('value', 6, 2);             // always metric; the app converts lb / in
            $t->date('measured_on');                // the user's local day
            $t->string('source', 16)->default('manual');
            $t->timestamps();
            $t->unique(['user_id', 'kind', 'measured_on']);
        });

        Schema::create('health_consents', function (Blueprint $t) {
            $t->id();
            $t->foreignId('user_id')->constrained()->cascadeOnDelete();
            $t->string('purpose', 32);              // lab_results
            $t->string('policy_version', 16);       // config('health.consent_version') when granted
            $t->timestamp('granted_at');
            $t->timestamp('withdrawn_at')->nullable();
            $t->timestamps();
            $t->index(['user_id', 'purpose']);
        });

        Schema::create('lab_results', function (Blueprint $t) {
            $t->id();
            $t->foreignId('user_id')->constrained()->cascadeOnDelete();
            $t->string('marker', 32);               // BiomarkerCatalog key
            $t->decimal('value', 12, 4);            // as printed on the report
            $t->string('unit', 16);                 // as printed on the report
            $t->decimal('value_std', 12, 4);        // in the marker's standard unit, for charts
            $t->decimal('ref_low', 12, 4)->nullable();   // the lab's range, in `unit`
            $t->decimal('ref_high', 12, 4)->nullable();
            $t->date('taken_on');
            $t->string('lab_name', 100)->nullable();
            $t->text('note')->nullable();           // encrypted at rest (model cast)
            $t->string('source', 16)->default('manual');
            $t->timestamps();
            $t->index(['user_id', 'marker', 'taken_on']);
        });

        // Existing users: their profile weight becomes the first point of their history.
        DB::table('users')->whereNotNull('weight_kg')->orderBy('id')
            ->chunkById(500, function ($users) {
                DB::table('body_measurements')->insert($users->map(fn ($u) => [
                    'user_id' => $u->id,
                    'kind' => 'weight',
                    'value' => $u->weight_kg,
                    'measured_on' => substr((string) ($u->updated_at ?? $u->created_at ?? now()), 0, 10),
                    'source' => 'manual',
                    'created_at' => now(),
                    'updated_at' => now(),
                ])->all());
            });
    }

    public function down(): void
    {
        Schema::dropIfExists('lab_results');
        Schema::dropIfExists('health_consents');
        Schema::dropIfExists('body_measurements');
    }
};

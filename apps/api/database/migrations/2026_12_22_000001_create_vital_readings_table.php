<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * M21: vitals read from Apple Health / Health Connect (SpO2, respiratory rate, body temperature,
 * blood pressure, blood glucose). Sensitive health data: stored only with active `vitals`
 * consent, erased when it is withdrawn. Raw values, never ranges or advice.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('vital_readings', function (Blueprint $t) {
            $t->id();
            $t->foreignId('user_id')->constrained()->cascadeOnDelete();
            $t->string('kind', 16);                 // VitalCatalog key
            $t->decimal('value', 7, 2);             // in the kind's unit (BP: systolic)
            $t->decimal('value2', 7, 2)->nullable(); // BP diastolic only
            $t->timestamp('measured_at');           // UTC
            $t->string('source', 16);               // healthkit | health_connect
            $t->string('external_id', 191);
            $t->timestamps();
            $t->unique(['user_id', 'source', 'external_id']);
            $t->index(['user_id', 'kind', 'measured_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('vital_readings');
    }
};

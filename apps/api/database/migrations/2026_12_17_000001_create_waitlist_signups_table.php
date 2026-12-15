<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('waitlist_signups', function (Blueprint $t) {
            $t->id();
            $t->string('email', 254)->unique();   // stored lowercased
            $t->string('platform', 16);            // iphone | android | both
            $t->string('source', 16)->nullable();  // where on the page: hero | cta
            $t->timestamp('consented_at');         // when they submitted with the privacy notice shown
            $t->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('waitlist_signups');
    }
};

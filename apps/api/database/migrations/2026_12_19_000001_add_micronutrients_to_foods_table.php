<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Micronutrients per 100 g, from USDA FoodData Central (database/data/usda_foods.php).
 * Null = not known for this food (mixed dishes), never zero by default.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('foods', function (Blueprint $t) {
            $t->decimal('vitamin_d_mcg', 8, 2)->nullable()->after('fat_g');
            $t->decimal('vitamin_b12_mcg', 8, 2)->nullable()->after('vitamin_d_mcg');
            $t->decimal('folate_mcg', 8, 1)->nullable()->after('vitamin_b12_mcg'); // µg DFE
            $t->decimal('iron_mg', 8, 2)->nullable()->after('folate_mcg');
            $t->decimal('calcium_mg', 8, 1)->nullable()->after('iron_mg');
            $t->string('nutrient_ref', 40)->nullable()->after('calcium_mg'); // e.g. usda-sr:173424
        });
    }

    public function down(): void
    {
        Schema::table('foods', function (Blueprint $t) {
            $t->dropColumn(['vitamin_d_mcg', 'vitamin_b12_mcg', 'folate_mcg', 'iron_mg', 'calcium_mg', 'nutrient_ref']);
        });
    }
};

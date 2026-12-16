<?php

/*
 * Which USDA FoodData Central (SR Legacy, public domain) entry each food takes its micronutrients from.
 * Reviewed by hand: one line per food, so a wrong match is easy to spot and fix.
 *
 * Rules:
 * - Only foods that ARE the ingredient (egg, rice, banana). Mixed dishes (biryani, samosa, curries)
 *   stay empty: their micronutrients are unknown, and we never guess.
 * - Generic foods use the UNFORTIFIED entry (unenriched rice, milk without added vitamin D): Indian
 *   staples usually aren't fortified, and under-counting is safer than over-counting. Fortified
 *   versions are separate foods.
 *
 * After editing: php artisan foods:usda-extract <unzipped SR Legacy CSV folder>, then db:seed.
 */
return [
    // Existing foods (FoodSeeder): micronutrients only; their kcal and servings are not changed.
    'existing' => [
        'egg' => 173424,            // Egg, whole, cooked, hard-boiled
        'milk' => 172217,           // Milk, whole, 3.25% milkfat, without added vitamin A and vitamin D
        'curd' => 171284,           // Yogurt, plain, whole milk
        'rice' => 169757,           // Rice, white, long-grain, regular, unenriched, cooked without salt
        'brown rice' => 169704,     // Rice, brown, long-grain, cooked
        'oats' => 173905,           // Cereals, oats, regular and quick, unenriched, cooked with water, without salt
        'roti' => 174075,           // Bread, chapati or roti, whole wheat, commercially prepared, frozen
        'dal' => 172437,            // Pigeon peas (red gram), mature seeds, cooked, boiled, without salt
        'rajma' => 175194,          // Beans, kidney, red, mature seeds, cooked, boiled, without salt
        'almonds' => 170567,        // Nuts, almonds
        'peanuts' => 172430,        // Peanuts, all types, raw
        'banana' => 173944,         // Bananas, raw
        'apple' => 171688,          // Apples, raw, with skin
        'orange' => 169097,         // Oranges, raw, all commercial varieties
        'mango' => 169910,          // Mangos, raw
        'papaya' => 169926,         // Papayas, raw
        'orange juice' => 169098,   // Orange juice, raw (not calcium-fortified)
        'coconut water' => 170174,  // Nuts, coconut water (liquid from coconuts)
        'chicken breast' => 171477, // Chicken, broilers or fryers, breast, meat only, cooked, roasted
    ],

    // New foods: everything (kcal included) from USDA. serving = [unit, grams] from USDA's portion table.
    'new' => [
        ['name' => 'fortified milk', 'aliases' => ['milk with vitamin d', 'vitamin d milk', 'toned milk with vitamin d'], 'fdc' => 171267, 'serving' => ['glass', 244]],
        ['name' => 'salmon', 'aliases' => ['salmon fillet', 'grilled salmon'], 'fdc' => 175168, 'serving' => ['piece', 85]],
        ['name' => 'sardines', 'aliases' => ['sardine', 'canned sardines', 'mathi', 'chaala'], 'fdc' => 175139, 'serving' => ['serving', 92]],
        ['name' => 'tuna', 'aliases' => ['canned tuna', 'tuna fish'], 'fdc' => 173709, 'serving' => ['serving', 85]],
        ['name' => 'mackerel', 'aliases' => ['bangda', 'bangude', 'ayala'], 'fdc' => 175120, 'serving' => ['piece', 88]],
        ['name' => 'prawns', 'aliases' => ['prawn', 'shrimp', 'jhinga'], 'fdc' => 175180, 'serving' => ['serving', 85]],
        ['name' => 'chicken liver', 'aliases' => ['liver', 'kaleji', 'chicken kaleji'], 'fdc' => 171061, 'serving' => ['serving', 85]],
        ['name' => 'mushrooms', 'aliases' => ['mushroom', 'khumb'], 'fdc' => 169252, 'serving' => ['cup', 156]],
        ['name' => 'spinach', 'aliases' => ['palak', 'boiled spinach', 'cooked spinach'], 'fdc' => 168463, 'serving' => ['cup', 180]],
        ['name' => 'broccoli', 'aliases' => [], 'fdc' => 169967, 'serving' => ['cup', 156]],
        ['name' => 'tofu', 'aliases' => ['bean curd'], 'fdc' => 172475, 'serving' => ['serving', 126]],
        ['name' => 'sesame seeds', 'aliases' => ['til', 'sesame'], 'fdc' => 170150, 'serving' => ['tbsp', 9]],
        ['name' => 'boiled chickpeas', 'aliases' => ['kabuli chana', 'garbanzo beans', 'boiled chana'], 'fdc' => 173757, 'serving' => ['cup', 164]],
        ['name' => 'lentils', 'aliases' => ['masoor', 'boiled lentils'], 'fdc' => 172421, 'serving' => ['cup', 198]],
        ['name' => 'dates', 'aliases' => ['date', 'khajur', 'khajoor'], 'fdc' => 171726, 'serving' => ['piece', 7.1]],
        ['name' => 'cheese', 'aliases' => ['cheddar', 'cheese slice'], 'fdc' => 173414, 'serving' => ['slice', 28]],
    ],
];

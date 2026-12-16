<?php

/*
 * Mixed dishes, built from a typical home recipe so their vitamins and minerals can be counted.
 * Each ingredient is a USDA FoodData Central (SR Legacy, public domain) entry; DishRecipes adds them up
 * per 100 g of the cooked dish. A rough household estimate, like the kcal in FoodSeeder: a home's
 * own recipe will differ. It is never presented as more than that.
 *
 * Rules:
 * - Grams are as they go into the pot. Pulses, rice and vegetables use USDA's COOKED (boiled) entry, so
 *   cooking losses of folate and other vitamins are already in the numbers; spices are raw.
 * - yield = cooked weight of the batch; omitted = the sum of the ingredients (water included).
 *   Breads and fried foods lose water, so they give it.
 * - If any ingredient has no USDA value for a nutrient, the dish has none either: never guessed.
 * - Unfortified, as in usda_foods.php. No Indian staple here is assumed to be fortified.
 * - Proxies (an ingredient USDA does not list) are marked PROXY and chosen to under-count, not over-count.
 *
 * 'existing' dishes (FoodSeeder) get micronutrients only: their kcal and servings stay as they are.
 * 'new' dishes get everything from the recipe, kcal included (source = recipe).
 *
 * After editing: php artisan foods:usda-extract <SR Legacy CSV folder> (if you added an ingredient), then db:seed.
 */
return [
    'ingredients' => [
        'water' => null,             // no nutrients
        // Pulses (cooked, boiled, without salt)
        'toor dal' => 172437,        // Pigeon peas (red gram), mature seeds, cooked, boiled, without salt
        'moong' => 174257,           // Mung beans, mature seeds, cooked, boiled, without salt
        'urad' => 174257,            // PROXY: mung beans (closest USDA relative of black gram, Vigna mungo), cooked
        'urad raw' => 174256,        // PROXY: Mung beans, mature seeds, raw (idli/dosa batter)
        'chickpeas' => 173757,       // Chickpeas (garbanzo beans, bengal gram), mature seeds, cooked, boiled, without salt
        'rajma' => 175194,           // Beans, kidney, red, mature seeds, cooked, boiled, without salt
        'besan' => 174288,           // Chickpea flour (besan)
        // Grains
        'rice' => 169757,            // Rice, white, long-grain, regular, unenriched, cooked without salt
        'rice raw' => 169756,        // Rice, white, long-grain, regular, raw, unenriched
        'poha' => 169756,            // PROXY: raw unenriched rice (flattened rice is not in USDA; its iron is under-counted)
        'atta' => 168893,            // Wheat flour, whole-grain
        'maida' => 169761,           // Wheat flour, white, all-purpose, unenriched
        'rava' => 168933,            // Semolina, unenriched
        // Vegetables (cooked, boiled, drained, without salt, unless raw)
        'onion' => 170001,           // Onions, cooked, boiled, drained, without salt
        'onion raw' => 170000,       // Onions, raw
        'tomato' => 170050,          // Tomatoes, red, ripe, cooked
        'tomato raw' => 170457,      // Tomatoes, red, ripe, raw, year round average
        'potato' => 170440,          // Potatoes, boiled, cooked without skin, flesh, without salt
        'cauliflower' => 170397,     // Cauliflower, cooked, boiled, drained, without salt
        'okra' => 169261,            // Okra, cooked, boiled, drained, without salt
        'eggplant' => 169229,        // Eggplant, cooked, boiled, drained, without salt
        'peas' => 170017,            // Peas, green, frozen, cooked, boiled, drained, without salt
        'carrot' => 170394,          // Carrots, cooked, boiled, drained, without salt
        'green beans' => 169141,     // Beans, snap, green, cooked, boiled, drained, without salt
        'spinach' => 168463,         // Spinach, cooked, boiled, drained, without salt
        'cucumber' => 168409,        // Cucumber, with peel, raw
        'green chili' => 170497,     // Peppers, hot chili, green, raw
        'garlic' => 169230,          // Garlic, raw
        'ginger' => 169231,          // Ginger root, raw
        'coriander leaves' => 169997, // Coriander (cilantro) leaves, raw
        'coconut' => 170169,         // Nuts, coconut meat, raw
        'coconut milk' => 170172,    // Nuts, coconut milk, raw (liquid expressed from grated meat and water)
        'tamarind' => 167763,        // Tamarinds, raw
        'lemon juice' => 167747,     // Lemon juice, raw
        'peanuts' => 173806,         // Peanuts, all types, dry-roasted, without salt
        // Spices
        'turmeric' => 172231,        // Spices, turmeric, ground
        'cumin' => 170923,           // Spices, cumin seed
        'chili powder' => 171319,    // Spices, chili powder
        'masala' => 170924,          // PROXY: Spices, curry powder (for garam/sambar masala)
        'mustard seed' => 170929,    // Spices, mustard seed, ground
        'fenugreek' => 171324,       // Spices, fenugreek seed
        // Fats, dairy, sugar
        'oil' => 171411,             // Oil, soybean, salad or cooking
        'ghee' => 173412,            // Butter oil, anhydrous (ghee; USDA's own ghee entry has no vitamin data)
        'butter' => 173430,          // Butter, without salt
        'cream' => 170859,           // Cream, fluid, heavy whipping
        'milk' => 172217,            // Milk, whole, 3.25% milkfat, without added vitamin A and vitamin D
        'curd' => 171284,            // Yogurt, plain, whole milk
        'paneer' => 170851,          // PROXY: Cheese, ricotta, whole milk (also an acid/heat-set whole-milk curd; leaner, so it under-counts)
        'sugar' => 169655,           // Sugars, granulated
        // Meat, fish, egg
        'chicken' => 172389,         // Chicken, broilers or fryers, thigh, meat only, cooked, stewed
        'mutton' => 175304,          // Game meat, goat, cooked, roasted
        'fish' => 175177,            // PROXY: Fish, tilapia, cooked, dry heat (a lean freshwater fish like rohu)
        'egg' => 173424,             // Egg, whole, cooked, hard-boiled
        'egg raw' => 171287,         // Egg, whole, raw, fresh
        // Drinks
        'tea' => 173227,             // Beverages, tea, black, brewed, prepared with tap water
        'coffee' => 171890,          // Beverages, coffee, brewed, prepared with tap water
    ],

    'existing' => [
        'paratha' => ['yield' => 300, 'ingredients' => ['atta' => 200, 'water' => 110, 'ghee' => 30]],
        'puri' => ['yield' => 300, 'ingredients' => ['atta' => 200, 'water' => 100, 'oil' => 60]],
        'jeera rice' => ['ingredients' => ['rice' => 600, 'ghee' => 20, 'cumin' => 4]],
        'biryani' => ['ingredients' => [
            'rice' => 600, 'chicken' => 300, 'onion' => 150, 'curd' => 100, 'oil' => 50, 'ginger' => 10,
            'garlic' => 10, 'chili powder' => 5, 'masala' => 5, 'turmeric' => 2, 'coriander leaves' => 10,
        ]],
        'khichdi' => ['ingredients' => ['rice' => 300, 'moong' => 300, 'water' => 150, 'ghee' => 20, 'turmeric' => 2, 'cumin' => 3]],
        'poha' => ['ingredients' => [
            'poha' => 150, 'water' => 250, 'onion' => 80, 'potato' => 80, 'peanuts' => 30, 'oil' => 20,
            'turmeric' => 2, 'mustard seed' => 3, 'green chili' => 5, 'lemon juice' => 10, 'coriander leaves' => 5,
        ]],
        'upma' => ['ingredients' => [
            'rava' => 100, 'water' => 300, 'onion' => 60, 'peas' => 30, 'oil' => 20, 'mustard seed' => 2,
            'green chili' => 5, 'ginger' => 5,
        ]],
        'idli' => ['ingredients' => ['rice raw' => 200, 'urad raw' => 100, 'water' => 350]],
        'dosa' => ['ingredients' => ['rice raw' => 200, 'urad raw' => 70, 'water' => 350, 'oil' => 40]],
        'sambar' => ['ingredients' => [
            'toor dal' => 200, 'water' => 400, 'tomato' => 100, 'onion' => 60, 'carrot' => 60, 'eggplant' => 60,
            'tamarind' => 15, 'oil' => 15, 'masala' => 10, 'mustard seed' => 2, 'turmeric' => 2,
        ]],
        'coconut chutney' => ['ingredients' => [
            'coconut' => 100, 'chickpeas' => 20, 'water' => 60, 'green chili' => 5, 'oil' => 5, 'mustard seed' => 2,
        ]],
        'omelette' => ['ingredients' => ['egg raw' => 100, 'onion raw' => 20, 'tomato raw' => 15, 'green chili' => 3, 'oil' => 5]],
        'chole' => ['ingredients' => [
            'chickpeas' => 400, 'water' => 100, 'onion' => 100, 'tomato' => 150, 'oil' => 30, 'ginger' => 10,
            'garlic' => 10, 'masala' => 8, 'chili powder' => 5, 'cumin' => 3,
        ]],
        'paneer' => ['ingredients' => ['paneer' => 100]],
        'paneer butter masala' => ['ingredients' => [
            'paneer' => 200, 'tomato' => 250, 'onion' => 50, 'butter' => 30, 'cream' => 50, 'sugar' => 5,
            'ginger' => 5, 'garlic' => 5, 'chili powder' => 4, 'masala' => 4,
        ]],
        'palak paneer' => ['ingredients' => [
            'spinach' => 300, 'paneer' => 150, 'onion' => 60, 'tomato' => 60, 'oil' => 20, 'cream' => 20,
            'ginger' => 5, 'garlic' => 5, 'masala' => 3, 'cumin' => 2,
        ]],
        'aloo sabzi' => ['ingredients' => [
            'potato' => 400, 'onion' => 50, 'tomato' => 60, 'oil' => 25, 'turmeric' => 2, 'cumin' => 3,
            'chili powder' => 3, 'coriander leaves' => 5,
        ]],
        'mixed veg' => ['ingredients' => [
            'carrot' => 100, 'green beans' => 100, 'peas' => 80, 'cauliflower' => 100, 'potato' => 80, 'onion' => 50,
            'tomato' => 60, 'oil' => 25, 'masala' => 4, 'turmeric' => 2, 'cumin' => 2,
        ]],
        'chicken curry' => ['ingredients' => [
            'chicken' => 400, 'water' => 150, 'onion' => 150, 'tomato' => 150, 'curd' => 50, 'oil' => 40,
            'ginger' => 10, 'garlic' => 10, 'masala' => 8, 'chili powder' => 5, 'turmeric' => 2,
        ]],
        'fish curry' => ['ingredients' => [
            'fish' => 400, 'water' => 100, 'onion' => 100, 'tomato' => 100, 'coconut milk' => 100, 'oil' => 30,
            'tamarind' => 10, 'masala' => 5, 'chili powder' => 5, 'turmeric' => 2,
        ]],
        'raita' => ['ingredients' => ['curd' => 200, 'cucumber' => 80, 'cumin' => 1, 'coriander leaves' => 3]],
        'salad' => ['ingredients' => ['cucumber' => 100, 'tomato raw' => 100, 'onion raw' => 50, 'lemon juice' => 10]],
        'samosa' => ['yield' => 400, 'ingredients' => [
            'maida' => 120, 'water' => 50, 'oil' => 80, 'potato' => 200, 'peas' => 40, 'masala' => 5, 'cumin' => 3,
        ]],
        'pakora' => ['yield' => 330, 'ingredients' => [
            'besan' => 100, 'onion raw' => 150, 'water' => 80, 'oil' => 50, 'green chili' => 5, 'masala' => 3,
        ]],
        'chai' => ['ingredients' => ['tea' => 100, 'milk' => 60, 'sugar' => 8]],
        'coffee' => ['ingredients' => ['coffee' => 60, 'milk' => 100, 'sugar' => 8]],
        'lassi' => ['ingredients' => ['curd' => 200, 'water' => 50, 'sugar' => 25]],
        'buttermilk' => ['ingredients' => ['curd' => 100, 'water' => 200, 'cumin' => 1]],
    ],

    // serving = [unit, grams of the cooked dish].
    'new' => [
        'aloo gobi' => [
            'aliases' => ['aloo gobhi', 'gobi aloo', 'aloo gobi sabzi', 'potato cauliflower'],
            'serving' => ['bowl', 150],
            'ingredients' => [
                'potato' => 250, 'cauliflower' => 300, 'onion' => 60, 'tomato' => 80, 'oil' => 30, 'ginger' => 5,
                'turmeric' => 2, 'cumin' => 3, 'chili powder' => 3, 'coriander leaves' => 5,
            ],
        ],
        'bhindi masala' => [
            'aliases' => ['bhindi', 'bhindi sabzi', 'bhindi fry', 'okra curry', 'bhendi'],
            'serving' => ['bowl', 150],
            'ingredients' => [
                'okra' => 400, 'onion' => 100, 'tomato' => 60, 'oil' => 30, 'turmeric' => 2, 'masala' => 3,
                'chili powder' => 3, 'cumin' => 2,
            ],
        ],
        'baingan bharta' => [
            'aliases' => ['baingan ka bharta', 'bharta', 'brinjal bharta', 'eggplant bharta'],
            'serving' => ['bowl', 150],
            'ingredients' => [
                'eggplant' => 500, 'onion' => 100, 'tomato' => 100, 'oil' => 25, 'garlic' => 10, 'ginger' => 5,
                'green chili' => 5, 'chili powder' => 2, 'coriander leaves' => 5,
            ],
        ],
        'matar paneer' => [
            'aliases' => ['mutter paneer', 'peas paneer', 'matar paneer curry'],
            'serving' => ['bowl', 200],
            'ingredients' => [
                'peas' => 200, 'paneer' => 150, 'water' => 100, 'tomato' => 150, 'onion' => 80, 'oil' => 25,
                'ginger' => 5, 'garlic' => 5, 'masala' => 4, 'chili powder' => 3, 'turmeric' => 2,
            ],
        ],
        'dal makhani' => [
            'aliases' => ['dal makhni', 'maa ki dal', 'black dal', 'kali dal'],
            'serving' => ['bowl', 200],
            'ingredients' => [
                'urad' => 300, 'rajma' => 60, 'water' => 100, 'tomato' => 120, 'butter' => 30, 'cream' => 40,
                'ginger' => 5, 'garlic' => 5, 'chili powder' => 3, 'masala' => 3,
            ],
        ],
        'moong dal' => [
            'aliases' => ['moong daal', 'mung dal', 'green moong dal', 'moong dal tadka'],
            'serving' => ['bowl', 200],
            'ingredients' => [
                'moong' => 400, 'water' => 150, 'tomato' => 50, 'ghee' => 15, 'turmeric' => 2, 'cumin' => 2,
                'garlic' => 5,
            ],
        ],
        'kadhi' => [
            'aliases' => ['kadi', 'kadhi pakora', 'punjabi kadhi', 'gujarati kadhi'],
            'serving' => ['bowl', 200],
            'ingredients' => [
                'curd' => 300, 'besan' => 40, 'water' => 400, 'onion' => 30, 'oil' => 15, 'turmeric' => 2,
                'mustard seed' => 2, 'fenugreek' => 1,
            ],
        ],
        'egg curry' => [
            'aliases' => ['anda curry', 'egg masala', 'egg gravy'],
            'serving' => ['bowl', 200],
            'ingredients' => [
                'egg' => 300, 'water' => 100, 'onion' => 100, 'tomato' => 120, 'oil' => 30, 'ginger' => 5,
                'garlic' => 5, 'masala' => 5, 'chili powder' => 3, 'turmeric' => 2,
            ],
        ],
        'mutton curry' => [
            'aliases' => ['mutton', 'mutton masala', 'goat curry', 'mutton gravy'],
            'serving' => ['bowl', 200],
            'ingredients' => [
                'mutton' => 400, 'water' => 150, 'onion' => 150, 'tomato' => 100, 'curd' => 60, 'oil' => 40,
                'ginger' => 10, 'garlic' => 10, 'masala' => 8, 'chili powder' => 5, 'turmeric' => 2,
            ],
        ],
        'besan chilla' => [
            'aliases' => ['chilla', 'cheela', 'besan cheela', 'besan ka chilla'],
            'serving' => ['piece', 90],
            'yield' => 280,
            'ingredients' => [
                'besan' => 100, 'water' => 120, 'onion raw' => 40, 'tomato raw' => 30, 'oil' => 15,
                'green chili' => 3, 'coriander leaves' => 5,
            ],
        ],
    ],
];

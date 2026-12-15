<?php

namespace Database\Seeders;

use App\Models\Food;
use Illuminate\Database\Seeder;

/**
 * Starter food list so the confirmation card shows real calories in v0.
 *
 * Values are rounded household-serving estimates (source = manual), good enough for a
 * daily total, not for clinical use. TODO: replace/extend with an IFCT 2017 (Indian) and
 * USDA FoodData Central import (source = ifct | usda) in a later milestone.
 *
 * Names are canonical lowercase, matching the parser prompt. Aliases cover spellings,
 * Hindi names and plurals, because FoodMatcher v1 is exact match only.
 * Idempotent: upserts on `name`.
 */
class FoodSeeder extends Seeder
{
    /** [name, aliases, kcal_per_serving, serving_unit, kcal_per_100] */
    private const FOODS = [
        // Breads and grains
        ['roti', ['rotis', 'chapati', 'chapatis', 'chapathi', 'phulka', 'phulkas', 'fulka'], 120, 'piece', 297],
        ['paratha', ['parathas', 'parantha', 'aloo paratha'], 260, 'piece', 326],
        ['naan', ['naans', 'butter naan'], 260, 'piece', 290],
        ['puri', ['puris', 'poori', 'pooris'], 100, 'piece', 400],
        ['rice', ['chawal', 'white rice', 'steamed rice', 'plain rice'], 205, 'bowl', 130],
        ['jeera rice', [], 250, 'bowl', 160],
        ['brown rice', [], 215, 'bowl', 112],
        ['biryani', ['chicken biryani', 'veg biryani'], 450, 'plate', 180],
        ['khichdi', ['khichri'], 300, 'bowl', 120],
        ['bread', ['bread slice', 'slices of bread', 'toast'], 75, 'slice', 265],
        ['oats', ['oatmeal', 'porridge'], 150, 'bowl', 68],
        // Breakfast
        ['poha', ['pohe', 'aval'], 250, 'plate', 130],
        ['upma', ['rava upma'], 250, 'plate', 125],
        ['idli', ['idlis', 'idly', 'idlies'], 60, 'piece', 146],
        ['dosa', ['dosas', 'plain dosa', 'masala dosa'], 170, 'piece', 168],
        ['sambar', ['sambhar'], 130, 'bowl', 65],
        ['coconut chutney', ['nariyal chutney'], 70, 'tbsp', 230],
        ['egg', ['eggs', 'boiled egg', 'anda', 'ande'], 78, 'piece', 155],
        ['omelette', ['omelet', 'egg omelette'], 150, 'piece', 154],
        // Dals, curries and sides
        ['dal', ['daal', 'dhal', 'dal tadka', 'yellow dal', 'toor dal'], 150, 'bowl', 116],
        ['rajma', ['rajma curry', 'kidney beans'], 210, 'bowl', 140],
        ['chole', ['chana masala', 'chhole', 'chickpea curry'], 240, 'bowl', 160],
        ['paneer', ['cottage cheese'], 80, 'piece', 265],
        ['paneer butter masala', ['paneer makhani'], 350, 'bowl', 230],
        ['palak paneer', [], 270, 'bowl', 180],
        ['aloo sabzi', ['aloo ki sabzi', 'potato curry'], 180, 'bowl', 120],
        ['mixed veg', ['sabzi', 'mixed vegetables', 'veg curry'], 150, 'bowl', 100],
        ['chicken curry', ['chicken masala'], 300, 'bowl', 190],
        ['fish curry', ['machli curry'], 250, 'bowl', 150],
        ['curd', ['dahi', 'yogurt', 'yoghurt'], 100, 'bowl', 61],
        ['raita', [], 90, 'bowl', 60],
        ['salad', ['green salad', 'kachumber'], 40, 'bowl', 25],
        // Snacks
        ['samosa', ['samosas'], 260, 'piece', 308],
        ['pakora', ['pakoras', 'pakoda', 'pakodas', 'bhajji'], 75, 'piece', 315],
        ['biscuit', ['biscuits', 'cookie', 'cookies'], 45, 'piece', 480],
        ['almonds', ['badam', 'almond'], 7, 'piece', 579],
        ['peanuts', ['moongphali', 'groundnuts'], 170, 'cup', 567],
        // Fruit
        ['banana', ['bananas', 'kela'], 105, 'piece', 89],
        ['apple', ['apples', 'seb'], 95, 'piece', 52],
        ['orange', ['oranges', 'santra'], 62, 'piece', 47],
        ['mango', ['mangoes', 'aam'], 200, 'piece', 60],
        ['papaya', [], 60, 'bowl', 43],
        // Drinks
        ['milk', ['doodh', 'glass of milk'], 150, 'glass', 61],
        ['chai', ['masala chai', 'tea', 'milk tea', 'cutting chai'], 80, 'cup', 50],
        ['coffee', ['filter coffee', 'milk coffee'], 90, 'cup', 55],
        ['black coffee', ['americano', 'espresso'], 5, 'cup', 2],
        ['lassi', ['sweet lassi'], 220, 'glass', 90],
        ['buttermilk', ['chaas', 'chhaas', 'mattha'], 40, 'glass', 16],
        ['coconut water', ['nariyal pani'], 45, 'glass', 19],
        ['orange juice', ['oj'], 110, 'glass', 45],
        // Global
        ['chicken breast', ['grilled chicken'], 165, 'piece', 165],
        ['pizza', ['pizza slice'], 285, 'slice', 266],
        ['burger', ['burgers'], 350, 'piece', 250],
        ['pasta', [], 350, 'plate', 158],
        ['sandwich', ['sandwiches'], 250, 'piece', 230],
        ['protein shake', ['whey', 'whey protein'], 120, 'glass', null],
    ];

    public function run(): void
    {
        $now = now();

        Food::upsert(
            array_map(fn (array $f) => [
                'name' => $f[0],
                'aliases' => json_encode($f[1]),
                'kcal_per_serving' => $f[2],
                'serving_unit' => $f[3],
                'kcal_per_100' => $f[4],
                'source' => 'manual',
                'created_at' => $now,
                'updated_at' => $now,
            ], self::FOODS),
            uniqueBy: ['name'],
            update: ['aliases', 'kcal_per_serving', 'serving_unit', 'kcal_per_100', 'source', 'updated_at'],
        );
    }
}

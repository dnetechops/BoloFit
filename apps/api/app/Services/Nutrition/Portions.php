<?php

namespace App\Services\Nutrition;

use App\Models\Food;

/**
 * Household portion units (M27): katori, bowl, plate, cup, glass, tbsp, tsp, piece, slice, g, ml.
 *
 * - canonical(): spellings and plurals to one unit ("katoris", "vati" -> katori; "pcs" -> piece;
 *   "kg" -> 1000 g; "serving" -> null, the food's own serving). Unknown words stay as they are.
 * - kcal(): calories for a food in any unit, in this order:
 *     1. g / ml: kcal_per_100.
 *     2. the food's own serving unit (or no unit): kcal_per_serving.
 *     3. two sized containers (katori on a bowl food): kcal_per_serving x size ratio.
 *     4. a sized container on any food with kcal_per_100: grams x kcal_per_100.
 *     5. otherwise null: unknown, never guessed (the user can add their own number).
 *
 * Sizes are typical Indian household measures (cooked food; ml for drinks, treated as grams like
 * the rest of the app). They are estimates, as the card says.
 */
final class Portions
{
    /** Grams (or ml) in one unit. "piece" and "slice" have no size: they depend on the food. */
    public const SIZES = [
        'tsp' => 5,
        'tbsp' => 15,
        'katori' => 150,
        'bowl' => 200,
        'cup' => 240,
        'glass' => 250,
        'plate' => 300,
    ];

    /** Spelling => [unit, multiplier]. A null unit means "one serving of the food". */
    private const ALIASES = [
        'g' => ['g', 1], 'gm' => ['g', 1], 'gms' => ['g', 1], 'gram' => ['g', 1], 'grams' => ['g', 1], 'gr' => ['g', 1],
        'kg' => ['g', 1000], 'kgs' => ['g', 1000], 'kilo' => ['g', 1000], 'kilogram' => ['g', 1000], 'kilograms' => ['g', 1000],
        'oz' => ['g', 28.35], 'ounce' => ['g', 28.35], 'ounces' => ['g', 28.35],
        'ml' => ['ml', 1], 'millilitre' => ['ml', 1], 'milliliter' => ['ml', 1], 'millilitres' => ['ml', 1], 'milliliters' => ['ml', 1],
        'l' => ['ml', 1000], 'litre' => ['ml', 1000], 'liter' => ['ml', 1000], 'litres' => ['ml', 1000], 'liters' => ['ml', 1000], 'ltr' => ['ml', 1000],
        'tsp' => ['tsp', 1], 'teaspoon' => ['tsp', 1], 'teaspoons' => ['tsp', 1], 'chammach' => ['tsp', 1], 'chamach' => ['tsp', 1],
        'tbsp' => ['tbsp', 1], 'tbs' => ['tbsp', 1], 'tablespoon' => ['tbsp', 1], 'tablespoons' => ['tbsp', 1],
        'katori' => ['katori', 1], 'katoris' => ['katori', 1], 'vati' => ['katori', 1], 'vatis' => ['katori', 1],
        'wati' => ['katori', 1], 'small bowl' => ['katori', 1], 'small bowls' => ['katori', 1],
        'bowl' => ['bowl', 1], 'bowls' => ['bowl', 1], 'big bowl' => ['bowl', 1], 'medium bowl' => ['bowl', 1],
        'cup' => ['cup', 1], 'cups' => ['cup', 1], 'mug' => ['cup', 1], 'mugs' => ['cup', 1],
        'glass' => ['glass', 1], 'glasses' => ['glass', 1],
        'plate' => ['plate', 1], 'plates' => ['plate', 1], 'full plate' => ['plate', 1], 'half plate' => ['plate', 0.5],
        'piece' => ['piece', 1], 'pieces' => ['piece', 1], 'pc' => ['piece', 1], 'pcs' => ['piece', 1], 'no' => ['piece', 1],
        'nos' => ['piece', 1], 'number' => ['piece', 1], 'whole' => ['piece', 1],
        'slice' => ['slice', 1], 'slices' => ['slice', 1],
        'serving' => [null, 1], 'servings' => [null, 1], 'portion' => [null, 1], 'portions' => [null, 1], 'helping' => [null, 1],
    ];

    /** @return array{0: string|null, 1: float} [unit, multiplier] */
    public static function canonical(?string $unit): array
    {
        $u = trim(preg_replace('/\s+/u', ' ', mb_strtolower((string) $unit)), " .\t");
        if ($u === '') {
            return [null, 1.0];
        }
        [$canon, $times] = self::ALIASES[$u] ?? [$u, 1];

        return [$canon, (float) $times];
    }

    /** Calories for $qty $unit of $food (null qty = 1), or null when it can't be known. */
    public static function kcal(Food $food, ?float $qty, ?string $unit): ?float
    {
        [$u, $times] = self::canonical($unit);
        $qty = ($qty ?? 1) * $times;
        $per100 = $food->kcal_per_100 === null ? null : (float) $food->kcal_per_100;
        $perServing = $food->kcal_per_serving === null ? null : (float) $food->kcal_per_serving;
        [$serving] = self::canonical($food->serving_unit);

        $kcal = match (true) {
            in_array($u, ['g', 'ml'], true) => $per100 === null ? null : $per100 * $qty / 100,
            $u === null || $u === $serving => $perServing === null ? null : $perServing * $qty,
            isset(self::SIZES[$u], self::SIZES[$serving ?? '']) && $perServing !== null => $perServing * $qty * self::SIZES[$u] / self::SIZES[$serving],
            isset(self::SIZES[$u]) && $per100 !== null => $per100 * self::SIZES[$u] * $qty / 100,
            default => null,
        };

        return $kcal === null ? null : round($kcal, 1);
    }

    /** Grams in $qty $unit when the unit has a fixed size (g, ml, kg, katori ...), else null. */
    public static function grams(?float $qty, ?string $unit): ?float
    {
        [$u, $times] = self::canonical($unit);
        $qty = ($qty ?? 1) * $times;

        return match (true) {
            in_array($u, ['g', 'ml'], true) => $qty,
            isset(self::SIZES[$u]) => $qty * self::SIZES[$u],
            default => null,
        };
    }
}

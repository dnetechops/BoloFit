<?php

namespace App\Services\VoiceLog;

use App\Models\MealEntry;
use App\Models\User;
use App\Models\VoiceLog;
use Carbon\CarbonImmutable;
use Illuminate\Database\Eloquent\ModelNotFoundException;

/**
 * The user's usual meals (M19): the same foods, amounts and meal slot saved at least twice in the
 * last 30 days. Tapping one makes a normal draft for the confirmation card, without a Groq call.
 * Only ever the user's own meals.
 */
class FrequentMeals
{
    public const DAYS = 30;

    public const MIN_TIMES = 2;

    public function __construct(private FoodMatcher $foods) {}

    /**
     * Most useful first: the slot for the time of day, then the most often eaten, then the most recent.
     *
     * @return list<array{key: string, meal_slot: string, label: string, times: int, last_logged_at: string,
     *     items: list<array{name: string, qty: float|null, unit: string|null}>}>
     */
    public function forUser(User $user, string $timezone, ?CarbonImmutable $now = null, int $limit = 5): array
    {
        $now ??= CarbonImmutable::now();
        $slotNow = self::slotAt($now->setTimezone($timezone));

        $groups = [];
        $meals = MealEntry::query()
            ->where('user_id', $user->id)
            ->where('logged_at', '>=', $now->subDays(self::DAYS)->utc())
            ->with('items')->orderByDesc('logged_at')->get();

        foreach ($meals as $meal) {
            $items = $meal->items->map(fn ($i) => [
                'name' => mb_strtolower(trim($i->name)),
                'qty' => $i->qty === null ? null : (float) $i->qty,
                'unit' => $i->unit === null ? null : mb_strtolower(trim($i->unit)),
            ])->filter(fn ($i) => $i['name'] !== '')->values()->all();
            if ($items === []) {
                continue;
            }

            $sorted = $items;
            usort($sorted, fn ($a, $b) => [$a['name'], $a['qty'], $a['unit']] <=> [$b['name'], $b['qty'], $b['unit']]);
            $key = substr(sha1($meal->meal_slot.'|'.json_encode($sorted)), 0, 12);

            // Meals are newest first, so the first one seen sets the item order shown.
            $groups[$key] ??= [
                'key' => $key,
                'meal_slot' => $meal->meal_slot,
                'label' => self::label($items),
                'times' => 0,
                'last_logged_at' => CarbonImmutable::parse($meal->logged_at)->utc()->toIso8601String(),
                'items' => $items,
            ];
            $groups[$key]['times']++;
        }

        $usual = array_values(array_filter($groups, fn ($g) => $g['times'] >= self::MIN_TIMES));
        usort($usual, fn ($a, $b) => [$b['meal_slot'] === $slotNow, $b['times'], $b['last_logged_at']]
            <=> [$a['meal_slot'] === $slotNow, $a['times'], $a['last_logged_at']]);

        return array_slice($usual, 0, $limit);
    }

    /** A draft (status draft, origin repeat) for one usual meal, logged now. 404 when it is not one of the user's. */
    public function draft(User $user, string $key, string $timezone): VoiceLog
    {
        $meal = collect($this->forUser($user, $timezone, limit: PHP_INT_MAX))->firstWhere('key', $key)
            ?? throw (new ModelNotFoundException)->setModel(MealEntry::class);

        $total = 0.0;
        $incomplete = false;
        $items = [];
        foreach ($meal['items'] as $item) {
            $match = $this->foods->match($item['name'], $item['qty'], $item['unit']);
            $items[] = $item + [
                'food_id' => $match['food_id'],
                'kcal' => $match['kcal'],
                'kcal_source' => $match['source'],
                'suggestion' => $match['suggestion'] ?? null,
            ];
            $incomplete = $incomplete || $match['kcal'] === null;
            $total += $match['kcal'] ?? 0;
        }

        $entry = [
            'type' => 'meal',
            'logged_at' => CarbonImmutable::now($timezone)->format('Y-m-d\TH:i'),
            'meal_slot' => $meal['meal_slot'],
            'food_items' => $items,
            'exercise_name' => null, 'duration_min' => null, 'distance_km' => null, 'sets' => null,
            'reps' => null, 'weight_kg' => null, 'water_ml' => null, 'sleep_hours' => null, 'note' => null,
            'kcal_total' => round($total),
            'kcal_incomplete' => $incomplete,
        ];

        return VoiceLog::create([
            'user_id' => $user->id,
            'source' => 'text',
            'origin' => 'repeat',
            'timezone' => $timezone,
            'transcript' => $meal['label'],
            'status' => 'draft',
            'parsed' => ['entries' => [$entry], 'schedule_changes' => [], 'unclear' => []],
        ]);
    }

    /** The meal slot for a local time: the chips for it come first. */
    public static function slotAt(CarbonImmutable $local): string
    {
        $h = $local->hour + $local->minute / 60;

        return match (true) {
            $h >= 4 && $h < 11 => 'breakfast',
            $h >= 11 && $h < 16 => 'lunch',
            $h >= 16 && $h < 18.5 => 'snack',
            default => 'dinner',
        };
    }

    /** "2 roti, dal, 1.5 bowl rice": an amount only when it is not one serving. */
    public static function label(array $items): string
    {
        return implode(', ', array_map(function (array $i) {
            $qty = $i['qty'];
            if ($qty === null || $qty == 1) {
                return $i['name'];
            }
            $n = rtrim(rtrim(number_format($qty, 2, '.', ''), '0'), '.');
            $unit = in_array($i['unit'], [null, 'piece'], true) ? '' : " {$i['unit']}";

            return "{$n}{$unit} {$i['name']}";
        }, $items));
    }
}

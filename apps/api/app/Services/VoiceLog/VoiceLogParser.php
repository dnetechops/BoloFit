<?php

namespace App\Services\VoiceLog;

use App\Services\Groq\GroqClient;
use Carbon\CarbonImmutable;

/**
 * Turns free text ("had poha for breakfast and ran 5k") into structured entries.
 * Rule: the LLM EXTRACTS. It never calculates calories — FoodMatcher does that from the food DB.
 */
class VoiceLogParser
{
    public function __construct(
        private GroqClient $groq,
        private FoodMatcher $foods,
    ) {}

    /**
     * @param  array  $schedule  user's current schedules: [['type'=>'meal','label'=>'Lunch','time'=>'13:00','days'=>[...]], ...]
     */
    public function parse(string $text, string $timezone, array $schedule = [], ?CarbonImmutable $now = null): array
    {
        $now ??= CarbonImmutable::now($timezone);

        $result = $this->groq->structured(
            messages: [
                ['role' => 'system', 'content' => $this->systemPrompt()],
                ['role' => 'user', 'content' => json_encode([
                    'now' => $now->format('Y-m-d\TH:i'),
                    'weekday' => strtolower($now->format('D')),
                    'timezone' => $timezone,
                    'user_schedule' => $schedule,
                    'utterance' => $text,
                ], JSON_UNESCAPED_UNICODE)],
            ],
            schemaName: 'voice_log',
            schema: self::schema(),
        );

        return $this->enrich($this->normalize($result));
    }

    public static function schema(): array
    {
        $path = config('groq.schema_path');
        $schema = json_decode(file_get_contents($path), true, flags: JSON_THROW_ON_ERROR);
        unset($schema['$comment']);

        return $schema;
    }

    private function systemPrompt(): string
    {
        return <<<'PROMPT'
You convert a user's spoken or typed health log into JSON matching the schema. Input may be English, Hindi or Hinglish, with filler words and speech-to-text errors.

Rules:
1. Extract ONLY what the user said they did or ate. Never invent foods, quantities, sets, reps or times.
2. One utterance can contain several entries (meals, exercises, water, sleep). Create one entry per meal and one entry per distinct exercise.
3. Food names: canonical, lowercase, English transliteration (e.g. "roti", "rajma chawal", "masala chai"). Split combined dishes only when the user lists them separately.
4. Quantities: keep the user's unit (piece, plate, bowl, cup, glass, slice, g, ml). If no quantity is given, qty = null.
5. meal_slot: use the word the user said (breakfast/lunch/dinner/snack, subah=breakfast, raat=dinner, shaam=snack). If not said, infer from the time of day and user_schedule. Small items between meals (tea, coffee, fruit, nuts) are snacks.
6. logged_at: resolve relative time ("yesterday", "this morning", "after dinner") against "now". If nothing indicates time, use "now". Never output a future time for a past event.
7. Water: convert to ml (1 glass = 250 ml, 1 litre = 1000 ml).
8. Sleep: sleep_hours as a number; compute from bed/wake times if given.
9. Exercise: "3 by 15" or "3x15" = sets 3, reps 15. Distances in km, weights in kg, durations in minutes.
10. schedule_changes ONLY when the user asks to set, change or stop a recurring reminder. "Weekdays" = mon-fri, "daily/roz/every day" = all 7 days. "Change my gym time" = action update.
11. If an essential detail is missing (food quantity for a vague meal, reps/sets, reminder frequency that a fixed-time schedule cannot express), still create the entry with nulls AND add one short follow-up question to "unclear".
12. Questions, advice requests or statements that log nothing (e.g. "skipped breakfast", "what should I eat?") produce empty entries and empty schedule_changes.
13. Unused fields must be null (or [] for food_items).
PROMPT;
    }

    /** Defensive clean-up: strict mode guarantees shape, not sense. */
    private function normalize(array $r): array
    {
        $r['entries'] = array_values(array_filter($r['entries'] ?? [], function ($e) {
            return match ($e['type'] ?? null) {
                'meal' => ! empty($e['food_items']),
                'exercise' => ! empty($e['exercise_name']),
                'water' => ($e['water_ml'] ?? 0) > 0,
                'sleep' => ($e['sleep_hours'] ?? 0) > 0,
                default => false,
            };
        }));
        $r['schedule_changes'] ??= [];
        $r['unclear'] ??= [];

        return $r;
    }

    /** Attach calories from the food DB. Unknown foods are flagged, never silently guessed. */
    private function enrich(array $r): array
    {
        foreach ($r['entries'] as &$entry) {
            if ($entry['type'] !== 'meal') {
                continue;
            }
            $total = 0.0;
            $estimated = false;
            foreach ($entry['food_items'] as &$item) {
                $match = $this->foods->match($item['name'], $item['qty'], $item['unit']);
                $item['food_id'] = $match['food_id'];
                $item['kcal'] = $match['kcal'];
                $item['kcal_source'] = $match['source']; // 'db' | 'unmatched'
                $item['suggestion'] = $match['suggestion'] ?? null; // "Did you mean ...?", never applied by itself
                if ($match['kcal'] === null) {
                    $estimated = true;
                } else {
                    $total += $match['kcal'];
                }
            }
            unset($item);
            $entry['kcal_total'] = round($total);
            $entry['kcal_incomplete'] = $estimated;
        }
        unset($entry);

        return $r;
    }
}

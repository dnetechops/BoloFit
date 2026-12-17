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
                    'user_schedule' => self::compactSchedule($schedule),
                    'utterance' => $text,
                ], JSON_UNESCAPED_UNICODE)],
            ],
            schemaName: 'voice_log',
            schema: self::modelSchema(),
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

    /**
     * M35: the schema as sent to the model: the contract minus its descriptions, whose guidance
     * lives once, in the system prompt. Same shape, so strict mode is unchanged. Saves ~150 tokens a log.
     */
    public static function modelSchema(): array
    {
        $strip = function (array $node) use (&$strip): array {
            unset($node['description']);
            foreach ($node as $k => $v) {
                if (is_array($v)) {
                    $node[$k] = $strip($v);
                }
            }

            return $node;
        };

        return $strip(self::schema());
    }

    /** M35: days as "daily" / "weekdays" / "mon,wed" instead of a 7-item list. Same meaning, fewer tokens. */
    public static function compactSchedule(array $schedule): array
    {
        $week = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];

        return array_map(function (array $s) use ($week) {
            $days = array_values(array_intersect($week, (array) ($s['days'] ?? [])));
            $s['days'] = match ($days) {
                $week => 'daily',
                array_slice($week, 0, 5) => 'weekdays',
                ['sat', 'sun'] => 'weekends',
                default => implode(',', $days),
            };

            return $s;
        }, $schedule);
    }

    private function systemPrompt(): string
    {
        // M35: trimmed from ~2,000 to ~1,400 characters, same rules, plus the schema's descriptions.
        return <<<'PROMPT'
Convert the user's health log into JSON for the schema. Input: English, Hindi or Hinglish, maybe with filler words and speech-to-text errors.
1. Extract only what they said they did or ate. Never invent foods, amounts, sets, reps or times.
2. One entry per meal and per distinct exercise; water and sleep are entries too.
3. Food name: canonical lowercase English transliteration ("roti", "rajma chawal", "masala chai"). Split dishes only if listed separately.
4. qty/unit as said (piece, plate, bowl, cup, glass, slice, tbsp, serving, g, ml). No amount: qty null.
5. meal_slot: as said (subah=breakfast, raat=dinner, shaam=snack), else from time of day and user_schedule. Tea, coffee, fruit, nuts between meals = snack.
6. logged_at: local YYYY-MM-DDTHH:MM; resolve "yesterday", "this morning", "after dinner" from now. No time cue = now. Never future for a past event.
7. water_ml: 1 glass = 250, 1 litre = 1000. sleep_hours: a number, from bed/wake times if given.
8. Exercise: canonical name ("running", "push-up", "bench press", "yoga"). "3x15" or "3 by 15" = sets 3, reps 15. km, kg, minutes.
9. schedule_changes only when asked to set, change or stop a recurring reminder. time 24h HH:MM. weekdays = mon-fri; daily/roz/every day = all 7. "Change my gym time" = update.
10. Essential detail missing (amount of a vague meal, sets/reps, a frequency a fixed-time reminder can't express): still add the entry with nulls, and one short question in unclear. Ask, never guess.
11. Questions, advice requests or non-events ("skipped breakfast", "what should I eat?"): no entries, no schedule_changes.
12. Unused fields null; food_items [] unless meal.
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

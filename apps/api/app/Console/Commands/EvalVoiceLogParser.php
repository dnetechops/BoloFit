<?php

namespace App\Console\Commands;

use App\Services\VoiceLog\VoiceLogParser;
use Carbon\CarbonImmutable;
use Illuminate\Console\Command;

/**
 * Runs the parser against data/test-utterances.jsonl and reports a pass rate.
 * This is the quality bar: run it on every prompt or model change.
 *
 *   php artisan voicelog:eval
 *   php artisan voicelog:eval --only=7,26,38 -v
 */
class EvalVoiceLogParser extends Command
{
    protected $signature = 'voicelog:eval
        {file? : Path to JSONL test set}
        {--only= : Comma-separated test ids}
        {--tz=Asia/Kolkata : Timezone to evaluate in}
        {--min=90 : Fail (exit 1) below this pass %}';

    protected $description = 'Evaluate voice-log parsing against the test utterance set';

    public function handle(VoiceLogParser $parser): int
    {
        $file = $this->argument('file') ?? base_path('../../data/test-utterances.jsonl');
        $only = $this->option('only') ? array_map('intval', explode(',', $this->option('only'))) : null;
        $now = CarbonImmutable::parse('2026-12-08 21:00', $this->option('tz')); // fixed clock = reproducible

        $schedule = [
            ['type' => 'meal', 'label' => 'Breakfast', 'time' => '08:30', 'days' => ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun']],
            ['type' => 'meal', 'label' => 'Lunch', 'time' => '13:00', 'days' => ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun']],
            ['type' => 'meal', 'label' => 'Dinner', 'time' => '20:30', 'days' => ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun']],
            ['type' => 'gym', 'label' => 'Gym', 'time' => '18:00', 'days' => ['mon', 'tue', 'wed', 'thu', 'fri']],
        ];

        $pass = 0;
        $total = 0;
        $rows = [];

        foreach (file($file, FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES) as $line) {
            $case = json_decode($line, true);
            if ($only && ! in_array($case['id'], $only, true)) {
                continue;
            }
            $total++;

            try {
                $out = $parser->parse($case['input'], $this->option('tz'), $schedule, $now);
                $fails = $this->check($case['expect'], $out);
            } catch (\Throwable $e) {
                $out = null;
                $fails = ['error: '.$e->getMessage()];
            }

            if (! $fails) {
                $pass++;
            }
            $rows[] = [$case['id'], mb_strimwidth($case['input'], 0, 55, '…'), $fails ? '✗ '.implode('; ', $fails) : '✓'];

            if ($this->output->isVerbose()) {
                $this->line(json_encode($out, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE));
            }
        }

        $this->table(['#', 'Input', 'Result'], $rows);
        $pct = $total ? round($pass / $total * 100, 1) : 0;
        $this->info("Pass: {$pass}/{$total} ({$pct}%)");

        return $pct >= (float) $this->option('min') ? self::SUCCESS : self::FAILURE;
    }

    private function check(array $expect, array $out): array
    {
        $fails = [];

        $types = array_column($out['entries'], 'type');
        $want = $expect['types'];
        sort($types);
        sort($want);
        if ($types !== $want) {
            $fails[] = 'types '.json_encode($types).' ≠ '.json_encode($want);
        }

        if (isset($expect['meal_slots'])) {
            $slots = array_values(array_filter(array_column($out['entries'], 'meal_slot')));
            if ($slots !== $expect['meal_slots']) {
                $fails[] = 'slots '.json_encode($slots).' ≠ '.json_encode($expect['meal_slots']);
            }
        }

        if (count($out['schedule_changes']) !== $expect['schedule_changes']) {
            $fails[] = 'schedule_changes '.count($out['schedule_changes']).' ≠ '.$expect['schedule_changes'];
        }

        if (isset($expect['has_unclear']) && $expect['has_unclear'] !== ! empty($out['unclear'])) {
            $fails[] = 'unclear expected '.($expect['has_unclear'] ? 'yes' : 'no');
        }

        return $fails;
    }
}

<?php

namespace App\Console\Commands;

use App\Services\Costs\GroqCostReport;
use Illuminate\Console\Command;

/** Cost per log from recorded Groq usage (M33). Reads the database only; calls nothing. */
class GroqCostReportCommand extends Command
{
    protected $signature = 'costs:report {--days=30 : Look back this many days} {--json : Print JSON}';

    protected $description = 'Groq cost per log and per user per month, from recorded usage';

    public function handle(GroqCostReport $report): int
    {
        $r = $report->forDays(max(1, (int) $this->option('days')));
        if ($this->option('json')) {
            $this->line(json_encode($r, JSON_PRETTY_PRINT));

            return self::SUCCESS;
        }

        $b = $r['budget'];
        $usd = fn (?float $v, int $d = 4) => $v === null ? '—' : '$'.number_format($v, $d);
        $this->info("Groq usage, last {$r['days']} days (prices: {$r['prices_as_of']}; check groq.com/pricing)");
        $this->table(['', 'Value'], [
            ['Logs sent to Groq', $r['logs'].' ('.$r['voice_logs'].' spoken)'],
            ['People', $r['users']],
            ['Calls: speech / parse / failed', "{$r['calls']['stt']} / {$r['calls']['parse']} / {$r['calls']['failed']}"],
            ['Tokens per parse: in / out', ($r['tokens']['prompt_per_parse'] ?? '—').' / '.($r['tokens']['completion_per_parse'] ?? '—')],
            ['Audio (estimated)', $r['audio_seconds'].' s'],
            ['Cost: speech / parse / total', $usd($r['cost']['stt']).' / '.$usd($r['cost']['parse']).' / '.$usd($r['cost']['total'])],
            ['Cost per log', $usd($r['per_log'], 6)],
            ['Logs per person per day', $r['logs_per_user_day'] ?? '—'],
            ['Cost per person per month', $usd($r['per_user_month'])],
            ['Not counted: eval / console calls', $usd($r['console_cost'])],
            ['Eval tokens per parse: in / out', ($c = $r['console_tokens_per_parse']) ? "{$c['in']} / {$c['out']} ({$c['calls']} calls)" : '—'],
            ['Answered by: Groq / OpenAI backup', "{$r['by_provider']['groq']} / {$r['by_provider']['openai']}"],
            ["Groq tokens in {$b['month']}", number_format($b['used']).($b['limit'] ? ' of '.number_format($b['limit']).' ('.round($b['share'] * 100, 1).' %)' : '')],
        ]);
        if ($b['alert']) {
            $this->warn('Groq token budget nearly used up: add keys, raise the plan, or set OPENAI_API_KEY as a backup.');
        }

        return self::SUCCESS;
    }
}

<?php

namespace App\Services\Costs;

use App\Models\GroqCall;
use App\Models\VoiceLog;
use Carbon\CarbonImmutable;

/**
 * What Groq (and the OpenAI backup, M34) costs per log, from recorded usage (GroqCall) and list prices (config/costs.php).
 * Only calls made while serving the app count (source = app): the eval command is reported apart.
 * Failed calls (non-2xx) are not billed by Groq and are left out of the cost.
 */
class GroqCostReport
{
    /**
     * @return array{days: int, logs: int, voice_logs: int, users: int, calls: array{stt: int, parse: int, failed: int},
     *     tokens: array{prompt: int, completion: int, prompt_per_parse: int|null, completion_per_parse: int|null},
     *     audio_seconds: float, cost: array{stt: float, parse: float, total: float},
     *     per_log: float|null, per_user_month: float|null, logs_per_user_day: float|null, console_cost: float,
     *     prices_as_of: string, console_tokens_per_parse: array{in: int, out: int, calls: int}|null, by_provider: array{groq: int, openai: int},
     *     budget: array{used: int, limit: int|null, share: float|null, alert: bool, month: string}}
     */
    public function __construct(private LlmBudget $budget) {}

    public function forDays(int $days = 30, ?CarbonImmutable $now = null): array
    {
        $since = ($now ?? CarbonImmutable::now())->subDays($days);
        $calls = GroqCall::query()->where('created_at', '>=', $since)->get();
        $ok = $calls->filter(fn (GroqCall $c) => $c->status >= 200 && $c->status < 300);
        $app = $ok->where('source', 'app');
        $stt = $app->where('kind', 'stt');
        $parse = $app->where('kind', 'parse');

        // Logs that went to Groq: usual-meal repeats (origin = repeat) never call it.
        $logs = VoiceLog::query()->where('created_at', '>=', $since)->whereNull('origin');
        $logCount = (clone $logs)->count();
        $users = (clone $logs)->distinct()->count('user_id');

        $cost = ['stt' => $this->sttCost($stt), 'parse' => $this->parseCost($parse)];
        $cost['total'] = $cost['stt'] + $cost['parse'];
        $perLog = $logCount === 0 ? null : $cost['total'] / $logCount;
        $perUserDay = $users === 0 ? null : $logCount / $users / $days;

        return [
            'days' => $days,
            'logs' => $logCount,
            'voice_logs' => (clone $logs)->where('source', 'voice')->count(),
            'users' => $users,
            'calls' => ['stt' => $stt->count(), 'parse' => $parse->count(), 'failed' => $calls->count() - $ok->count()],
            'tokens' => [
                'prompt' => (int) $parse->sum('prompt_tokens'),
                'completion' => (int) $parse->sum('completion_tokens'),
                'prompt_per_parse' => $parse->isEmpty() ? null : (int) round($parse->avg('prompt_tokens')),
                'completion_per_parse' => $parse->isEmpty() ? null : (int) round($parse->avg('completion_tokens')),
            ],
            'audio_seconds' => round((float) $stt->sum('audio_seconds'), 1),
            'cost' => array_map(fn ($v) => round($v, 4), $cost),
            'per_log' => $perLog === null ? null : round($perLog, 6),
            'logs_per_user_day' => $perUserDay === null ? null : round($perUserDay, 2),
            'per_user_month' => $perLog === null || $perUserDay === null ? null : round($perLog * $perUserDay * 30, 4),
            'console_cost' => round($this->sttCost($ok->where('source', 'console')->where('kind', 'stt'))
                + $this->parseCost($ok->where('source', 'console')->where('kind', 'parse')), 4),
            'prices_as_of' => (string) config('costs.groq.prices_as_of'),
            // M35: tokens per parse in eval runs (real Groq, fixed set): compare before/after a prompt change.
            'console_tokens_per_parse' => $this->perParse($ok->where('source', 'console')->where('kind', 'parse')),
            // M34: who answered (backup use shows Groq limits being hit) and this month's Groq budget.
            'by_provider' => ['groq' => $app->where('provider', 'groq')->count(), 'openai' => $app->where('provider', 'openai')->count()],
            'budget' => $this->budget->groqThisMonth($now),
        ];
    }

    /** @return array{in: int, out: int, calls: int}|null */
    private function perParse($calls): ?array
    {
        return $calls->isEmpty() ? null : [
            'in' => (int) round($calls->avg('prompt_tokens')),
            'out' => (int) round($calls->avg('completion_tokens')),
            'calls' => $calls->count(),
        ];
    }

    private function sttCost($calls): float
    {
        return $calls->sum(function (GroqCall $c) {
            $price = 'costs.'.($c->provider ?: 'groq');
            $seconds = max((float) config("{$price}.stt_min_seconds"), (float) $c->audio_seconds);

            return $seconds / 3600 * (float) config("{$price}.stt_per_hour");
        });
    }

    private function parseCost($calls): float
    {
        return $calls->sum(function (GroqCall $c) {
            $price = 'costs.'.($c->provider ?: 'groq');

            return $c->prompt_tokens / 1e6 * (float) config("{$price}.parse_input_per_m")
                + $c->completion_tokens / 1e6 * (float) config("{$price}.parse_output_per_m");
        });
    }
}

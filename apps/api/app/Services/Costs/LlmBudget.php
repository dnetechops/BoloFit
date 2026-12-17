<?php

namespace App\Services\Costs;

use App\Models\GroqCall;
use Carbon\CarbonImmutable;

/**
 * Groq tokens used this calendar month (UTC) against llm.groq_monthly_tokens (M34), e.g. the free
 * allowance. Every successful Groq call counts, eval runs included: they draw on the same account.
 * An alert only; the gateway routes on Groq's real answers.
 */
class LlmBudget
{
    /** @return array{used: int, limit: int|null, share: float|null, alert: bool, month: string} */
    public function groqThisMonth(?CarbonImmutable $now = null): array
    {
        $start = ($now ?? CarbonImmutable::now('UTC'))->setTimezone('UTC')->startOfMonth();
        $used = (int) GroqCall::query()
            ->where('provider', 'groq')->where('kind', 'parse')
            ->whereBetween('status', [200, 299])
            ->where('created_at', '>=', $start)
            ->selectRaw('COALESCE(SUM(prompt_tokens), 0) + COALESCE(SUM(completion_tokens), 0) AS t')
            ->value('t');
        $limit = (int) config('llm.groq_monthly_tokens');
        $share = $limit > 0 ? $used / $limit : null;

        return [
            'used' => $used,
            'limit' => $limit > 0 ? $limit : null,
            'share' => $share === null ? null : round($share, 4),
            'alert' => $share !== null && $share >= (float) config('llm.alert_at', 0.8),
            'month' => $start->format('Y-m'),
        ];
    }
}

<?php

namespace App\Services\Admin;

use App\Models\Food;
use App\Models\MealItem;
use App\Models\OwnFood;
use App\Models\User;
use App\Models\VoiceLog;
use App\Models\WaitlistSignup;
use App\Services\VoiceLog\FoodSearch;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;

/**
 * Numbers for the admin pages. Counts and account details only: never anyone's meals, transcripts or
 * health values (the app promises users that only they can see those).
 */
class AdminStats
{
    /** A food name is shown only once this many different people logged it (no one-person trails). */
    public const MIN_PEOPLE_PER_FOOD = 2;

    public function __construct(private FoodSearch $search) {}

    /** @return array<string, mixed> */
    public function overview(): array
    {
        $week = now()->subDays(7);
        $logs = VoiceLog::query()->where('created_at', '>=', $week)
            ->select('status', DB::raw('count(*) as n'))->groupBy('status')->pluck('n', 'status')
            ->map(fn ($n) => (int) $n);
        $finished = $logs->only(['confirmed', 'discarded', 'draft', 'failed'])->sum();
        $items = MealItem::query()->where('created_at', '>=', $week);
        $itemCount = (clone $items)->count();

        return [
            'users' => User::count(),
            'users_new_7d' => User::where('created_at', '>=', $week)->count(),
            'users_active_7d' => VoiceLog::where('created_at', '>=', $week)->distinct()->count('user_id'),
            'health_connected' => DB::table('daily_metrics')->distinct()->count('user_id'),
            'logs_7d' => $logs->sum(),
            'logs_by_status_7d' => $logs->all(),
            'repeat_logs_7d' => VoiceLog::where('created_at', '>=', $week)->where('origin', 'repeat')->count(),
            'parse_ok_rate_7d' => $finished === 0 ? null : round(100 * ($finished - ($logs['failed'] ?? 0)) / $finished),
            'meal_items_7d' => $itemCount,
            'food_match_rate_7d' => $itemCount === 0 ? null
                : round(100 * (clone $items)->whereNotNull('food_id')->count() / $itemCount),
            'foods' => Food::count(),
            // M26: counts only; the foods themselves stay private (popular names show in unmatchedFoods).
            'own_foods' => OwnFood::count(),
            'own_food_users' => OwnFood::distinct()->count('user_id'),
            'waitlist' => WaitlistSignup::count(),
            'waitlist_by_platform' => WaitlistSignup::query()->select('platform', DB::raw('count(*) as n'))
                ->groupBy('platform')->pluck('n', 'platform')->map(fn ($n) => (int) $n)->all(),
        ];
    }

    /**
     * Food names with no calorie match, most-logged first, only when several people logged them.
     * Each row adds `closest`: the food FoodSearch would match or suggest now (null if none), so the
     * admin can add the name as its alias in one click.
     */
    public function unmatchedFoods(int $days = 30, int $limit = 20): Collection
    {
        return DB::table('meal_items')
            ->join('meal_entries', 'meal_entries.id', '=', 'meal_items.meal_entry_id')
            ->whereNull('meal_items.food_id')
            ->where('meal_items.created_at', '>=', now()->subDays($days))
            ->select('meal_items.name', DB::raw('count(*) as times'), DB::raw('count(distinct meal_entries.user_id) as people'))
            ->groupBy('meal_items.name')
            ->havingRaw('count(distinct meal_entries.user_id) >= ?', [self::MIN_PEOPLE_PER_FOOD])
            ->orderByDesc('times')->orderBy('meal_items.name')
            ->limit($limit)->get()
            ->each(function (object $row) {
                $found = $this->search->resolve($row->name);
                $row->closest = $found['food'] ?? $found['suggestion'];
            });
    }

    public function users(?string $search): LengthAwarePaginator
    {
        return User::query()
            ->when($search, fn ($q, $s) => $q->where(fn ($q) => $q
                ->where('email', 'like', '%'.addcslashes($s, '%_').'%')
                ->orWhere('name', 'like', '%'.addcslashes($s, '%_').'%')))
            ->withCount('voiceLogs')
            ->withMax('voiceLogs', 'created_at')
            ->withExists('dailyMetrics')
            ->orderByDesc('id')
            ->paginate(50)->withQueryString();
    }

    public function waitlist(?string $platform): LengthAwarePaginator
    {
        return WaitlistSignup::query()
            ->when($platform, fn ($q, $p) => $q->whereIn('platform', [$p, 'both']))
            ->orderByDesc('id')->paginate(100)->withQueryString();
    }
}

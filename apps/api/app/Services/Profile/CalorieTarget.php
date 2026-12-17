<?php

namespace App\Services\Profile;

use App\Enums\ActivityLevel;
use App\Enums\Sex;
use App\Models\User;
use Carbon\CarbonImmutable;

/**
 * A daily calorie goal: the user's own number, else an estimate of what they burn in a day
 * (Mifflin-St Jeor BMR x activity factor, rounded to 50). Maintenance only: no deficit, no
 * weight-loss plan, no advice. No estimate under 18 or without weight, height and date of birth.
 */
class CalorieTarget
{
    /**
     * @return array{value: ?int, custom: bool, suggested: ?int, activity_level: string, missing: list<string>}
     */
    public static function for(User $user, ?CarbonImmutable $today = null): array
    {
        $level = ActivityLevel::tryFrom((string) $user->activity_level) ?? ActivityLevel::Sedentary;
        $missing = array_values(array_filter([
            $user->weight_kg ? null : 'weight_kg',
            $user->height_cm ? null : 'height_cm',
            $user->date_of_birth ? null : 'date_of_birth',
        ]));
        $suggested = null;
        if ($missing === []) {
            $age = $user->date_of_birth->diffInYears($today ?? CarbonImmutable::now($user->timezone ?: 'UTC'));
            if ($age < 18) {
                $missing[] = 'adult';
            } else {
                $suggested = self::estimate((float) $user->weight_kg, (float) $user->height_cm, (int) floor($age), $user->sex, $level);
            }
        }
        $custom = $user->daily_kcal_goal !== null;

        return [
            'value' => $custom ? (int) $user->daily_kcal_goal : $suggested,
            'custom' => $custom,
            'suggested' => $suggested,
            'activity_level' => $level->value,
            'missing' => $missing,
        ];
    }

    /** Female -161, male +5; other or unset uses the midpoint (-78). */
    public static function estimate(float $kg, float $cm, int $age, ?Sex $sex, ActivityLevel $level): int
    {
        $s = match ($sex) {
            Sex::Female => -161,
            Sex::Male => 5,
            default => -78,
        };
        $bmr = 10 * $kg + 6.25 * $cm - 5 * $age + $s;

        return (int) (round($bmr * $level->factor() / 50) * 50);
    }
}

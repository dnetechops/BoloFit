<?php

namespace App\Models;

use App\Enums\Sex;
// use Illuminate\Contracts\Auth\MustVerifyEmail;
use Database\Factories\UserFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Attributes\Hidden;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Laravel\Sanctum\HasApiTokens;

#[Fillable([
    'name', 'email', 'password', 'timezone', 'height_cm', 'weight_kg',
    'date_of_birth', 'sex', 'daily_water_goal_ml', 'daily_step_goal',
    'daily_kcal_goal', 'activity_level',
])]
#[Hidden(['password', 'remember_token'])]
class User extends Authenticatable
{
    /** @use HasFactory<UserFactory> */
    use HasApiTokens, HasFactory, Notifiable;

    /**
     * Get the attributes that should be cast.
     *
     * @return array<string, string>
     */
    protected function casts(): array
    {
        return [
            'email_verified_at' => 'datetime',
            'password' => 'hashed',
            'height_cm' => 'float',
            'weight_kg' => 'float',
            'date_of_birth' => 'date',
            'sex' => Sex::class,
            'daily_water_goal_ml' => 'integer',
            'daily_step_goal' => 'integer',
            'daily_kcal_goal' => 'integer',
        ];
    }

    public function voiceLogs(): HasMany
    {
        return $this->hasMany(VoiceLog::class);
    }

    public function mealEntries(): HasMany
    {
        return $this->hasMany(MealEntry::class);
    }

    public function exerciseEntries(): HasMany
    {
        return $this->hasMany(ExerciseEntry::class);
    }

    public function waterEntries(): HasMany
    {
        return $this->hasMany(WaterEntry::class);
    }

    public function sleepEntries(): HasMany
    {
        return $this->hasMany(SleepEntry::class);
    }

    public function schedules(): HasMany
    {
        return $this->hasMany(Schedule::class);
    }

    public function dailyMetrics(): HasMany
    {
        return $this->hasMany(DailyMetric::class);
    }
}

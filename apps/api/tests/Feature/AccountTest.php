<?php

use App\Models\MealItem;
use App\Models\User;
use App\Models\VoiceLog;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\RateLimiter;

beforeEach(function () {
    $this->travelTo(CarbonImmutable::parse('2026-12-15T10:00:00+05:30'));
    $this->user = User::factory()->create(['timezone' => 'Asia/Kolkata', 'name' => 'Asha']);
    $this->token = $this->user->createToken('phone')->plainTextToken;
    $this->withToken($this->token);
    RateLimiter::clear('export:'.$this->user->id);
    RateLimiter::clear('account-delete:'.$this->user->id);
});

function fillAccount(User $u): void
{
    $m = $u->mealEntries()->create(['meal_slot' => 'lunch', 'logged_at' => '2026-12-15 07:30:00', 'kcal_total' => 240, 'kcal_incomplete' => false]);
    $m->items()->create(['name' => 'roti', 'qty' => 2, 'unit' => 'piece', 'kcal' => 240]);
    $u->exerciseEntries()->create(['name' => 'Walk', 'logged_at' => '2026-12-15 01:00:00', 'duration_min' => 30]);
    $u->waterEntries()->create(['ml' => 250, 'logged_at' => '2026-12-15 03:00:00']);
    $u->sleepEntries()->create(['hours' => 7, 'logged_at' => '2026-12-15 00:30:00']);
    $u->schedules()->create(['type' => 'water', 'label' => 'Water', 'time' => '11:00', 'days' => ['mon'], 'active' => true]);
    $u->dailyMetrics()->create(['day' => CarbonImmutable::parse('2026-12-15'), 'source' => 'healthkit', 'steps' => 4200]);
    VoiceLog::create(['user_id' => $u->id, 'source' => 'text', 'transcript' => '2 rotis for lunch', 'status' => 'confirmed']);
}

it('exports everything I logged, in my timezone', function () {
    fillAccount($this->user);
    fillAccount(User::factory()->create());

    $this->getJson('/api/v1/me/export')->assertOk()
        ->assertJsonPath('data.format_version', 1)
        ->assertJsonPath('data.exported_at', '2026-12-15T10:00:00+05:30')
        ->assertJsonPath('data.profile.name', 'Asha')
        ->assertJsonCount(1, 'data.meals')
        ->assertJsonPath('data.meals.0.logged_at', '2026-12-15T13:00:00+05:30')
        ->assertJsonPath('data.meals.0.items.0.name', 'roti')
        ->assertJsonPath('data.exercises.0.name', 'Walk')
        ->assertJsonPath('data.water.0.ml', 250)
        ->assertJsonPath('data.sleep.0.hours', 7)
        ->assertJsonPath('data.schedules.0.label', 'Water')
        ->assertJsonPath('data.daily_metrics.0.day', '2026-12-15')
        ->assertJsonPath('data.daily_metrics.0.steps', 4200)
        ->assertJsonPath('data.voice_logs.0.transcript', '2 rotis for lunch')
        ->assertJsonMissingPath('data.profile.password');
});

it('exports an empty account', function () {
    $this->getJson('/api/v1/me/export')->assertOk()
        ->assertJsonPath('data.meals', [])
        ->assertJsonPath('data.voice_logs', []);
});

it('limits exports to 10 an hour', function () {
    foreach (range(1, 10) as $_) {
        $this->getJson('/api/v1/me/export')->assertOk();
    }
    $this->getJson('/api/v1/me/export')->assertTooManyRequests();
});

it('deletes the account, every entry and every token', function () {
    fillAccount($this->user);
    $this->user->createToken('tablet');
    $other = User::factory()->create();
    fillAccount($other);

    $this->deleteJson('/api/v1/me', ['password' => 'password'])->assertNoContent();

    expect(User::find($this->user->id))->toBeNull()
        ->and(DB::table('personal_access_tokens')->where('tokenable_id', $this->user->id)->count())->toBe(0);
    foreach (['meal_entries', 'exercise_entries', 'water_entries', 'sleep_entries', 'schedules', 'daily_metrics', 'voice_logs'] as $table) {
        expect(DB::table($table)->where('user_id', $this->user->id)->count())->toBe(0, $table)
            ->and(DB::table($table)->where('user_id', $other->id)->count())->toBe(1, "other user's {$table}");
    }
    expect(MealItem::count())->toBe(1, "only the other user's item is left");

    $this->app['auth']->forgetGuards();
    $this->withToken($this->token)->getJson('/api/v1/me')->assertUnauthorized();
});

it('needs the right password to delete', function () {
    $this->deleteJson('/api/v1/me', ['password' => 'wrong'])->assertUnprocessable()
        ->assertJsonValidationErrors('password');
    $this->deleteJson('/api/v1/me', [])->assertUnprocessable()->assertJsonValidationErrors('password');

    expect(User::find($this->user->id))->not->toBeNull();
});

it('limits delete attempts to 5 a minute', function () {
    foreach (range(1, 5) as $_) {
        $this->deleteJson('/api/v1/me', ['password' => 'wrong'])->assertUnprocessable();
    }
    $this->deleteJson('/api/v1/me', ['password' => 'password'])->assertTooManyRequests();
});

it('requires a token', function () {
    $this->app['auth']->forgetGuards();
    $this->withHeaders(['Authorization' => ''])->getJson('/api/v1/me/export')->assertUnauthorized();
});

<?php

use App\Models\Food;
use App\Models\OwnFood;
use App\Models\User;
use App\Models\VoiceLog;
use App\Services\Admin\BetaMetrics;
use Carbon\CarbonImmutable;

/* M28: /admin/metrics. Counts and rates only; admin accounts left out. */

beforeEach(function () {
    config(['admin.emails' => ['boss@dne.test']]);
    $this->admin = User::factory()->create(['email' => 'Boss@dne.test']);
    $this->travelTo(CarbonImmutable::parse('2026-12-17 12:00', 'UTC')); // a Thursday
});

/** A log by $u at $at (UTC). */
function metricLog(User $u, string $at, string $status = 'confirmed', string $source = 'text', ?string $origin = null): VoiceLog
{
    $log = VoiceLog::create(['user_id' => $u->id, 'source' => $source, 'origin' => $origin, 'transcript' => 'x', 'status' => $status, 'timezone' => 'UTC']);
    $log->forceFill(['created_at' => CarbonImmutable::parse($at, 'UTC')])->save();

    return $log;
}

function signedUp(string $at): User
{
    $u = User::factory()->create();
    $u->forceFill(['created_at' => CarbonImmutable::parse($at, 'UTC')])->save();

    return $u;
}

it('counts day 1, 7 and 30 retention only for people whose day is over', function () {
    // Week of 9 Nov: both reached day 30.
    $a = signedUp('2026-11-10 09:00');
    metricLog($a, '2026-11-11 10:00');  // day 1
    metricLog($a, '2026-11-17 10:00');  // day 7
    metricLog($a, '2026-12-10 10:00');  // day 30
    $b = signedUp('2026-11-12 09:00');
    metricLog($b, '2026-11-12 09:30');  // day 0 only: not a return
    // This week: day 1 over for c only; nobody reached day 7.
    $c = signedUp('2026-12-15 08:00');
    metricLog($c, '2026-12-16 09:00');  // day 1
    signedUp('2026-12-17 08:00');        // day 1 not over yet
    // An admin who comes back daily is left out.
    $this->admin->forceFill(['created_at' => CarbonImmutable::parse('2026-12-15 08:00')])->save();
    metricLog($this->admin, '2026-12-16 09:00');

    $rows = collect(app(BetaMetrics::class)->retention());
    $nov = $rows->firstWhere('week', '2026-11-09');
    $dec = $rows->firstWhere('week', '2026-12-14');
    $all = $rows->firstWhere('week', 'all');

    expect($nov['signed_up'])->toBe(2)
        ->and($nov['days'][1])->toBe(['eligible' => 2, 'returned' => 1, 'pct' => 50])
        ->and($nov['days'][30])->toBe(['eligible' => 2, 'returned' => 1, 'pct' => 50])
        ->and($dec['signed_up'])->toBe(2)
        ->and($dec['days'][1])->toBe(['eligible' => 1, 'returned' => 1, 'pct' => 100])
        ->and($dec['days'][7])->toBe(['eligible' => 0, 'returned' => 0, 'pct' => null])
        ->and($all['signed_up'])->toBe(4)
        ->and($all['days'][1])->toBe(['eligible' => 3, 'returned' => 2, 'pct' => 67])
        ->and($rows->first()['week'])->toBe('2026-12-14'); // newest first
});

it('splits saved logs and meals by voice, typed and usual-meal chip', function () {
    $u = User::factory()->create();
    foreach ([['voice', null], ['voice', null], ['text', null], ['text', 'repeat']] as [$source, $origin]) {
        $log = metricLog($u, '2026-12-16 09:00', 'confirmed', $source, $origin);
        $u->mealEntries()->create(['voice_log_id' => $log->id, 'meal_slot' => 'lunch', 'logged_at' => now(), 'kcal_total' => 100]);
    }
    metricLog($u, '2026-12-16 09:00', 'discarded', 'voice');      // not saved
    metricLog($u, '2026-10-01 09:00', 'confirmed', 'voice');      // too old
    metricLog($this->admin, '2026-12-16 09:00', 'confirmed', 'voice'); // admin

    expect(app(BetaMetrics::class)->logMix())->toBe([
        'logs' => ['voice' => 2, 'typed' => 1, 'usual' => 1],
        'meals' => ['voice' => 2, 'typed' => 1, 'usual' => 1],
        'voice_meal_pct' => 50,
    ]);
});

it('reports what happened to parsed logs, without usual-meal chips', function () {
    $u = User::factory()->create();
    foreach (['confirmed', 'confirmed', 'confirmed', 'discarded', 'failed'] as $s) {
        metricLog($u, '2026-12-16 09:00', $s);
    }
    metricLog($u, '2026-12-17 09:00', 'draft');          // left 3 h: abandoned
    metricLog($u, '2026-12-17 11:30', 'draft');          // still open
    metricLog($u, '2026-12-16 09:00', 'confirmed', 'text', 'repeat'); // no parser

    expect(app(BetaMetrics::class)->parser())->toMatchArray([
        'total' => 7, 'confirmed' => 3, 'discarded' => 1, 'failed' => 1, 'abandoned' => 1, 'pending' => 1,
        'confirmed_pct' => 43, 'failed_pct' => 14,
    ]);
});

it('splits food calories by source and lists own foods only once 3 people added them', function () {
    $u = User::factory()->create();
    $m = $u->mealEntries()->create(['meal_slot' => 'lunch', 'logged_at' => now(), 'kcal_total' => 100, 'kcal_incomplete' => true]);
    $m->items()->create(['name' => 'roti', 'kcal' => 120, 'food_id' => null]); // own number
    $m->items()->create(['name' => 'thepla', 'kcal' => null]);              // unknown
    $food = Food::create(['name' => 'dal', 'kcal_per_serving' => 150, 'serving_unit' => 'bowl', 'source' => 'manual']);
    $m->items()->create(['name' => 'dal', 'kcal' => 150, 'food_id' => $food->id]);
    $m->items()->create(['name' => 'dal', 'kcal' => 150, 'food_id' => $food->id]);

    foreach ([User::factory()->create(), User::factory()->create(), $u] as $who) {
        OwnFood::create(['user_id' => $who->id, 'name' => 'thepla', 'name_key' => 'tepla', 'unit' => '', 'kcal' => 100]);
    }
    OwnFood::create(['user_id' => $u->id, 'name' => 'khakhra', 'name_key' => 'kakra', 'unit' => '', 'kcal' => 90]);

    $f = app(BetaMetrics::class)->foods();
    expect($f)->toMatchArray(['items' => 4, 'food_list' => 2, 'own' => 1, 'unknown' => 1, 'unknown_pct' => 25])
        ->and($f['own_names']->pluck('name')->all())->toBe(['thepla'])
        ->and($f['own_names'][0]->people)->toBe(3);
});

it('shows weekly activity, oldest first', function () {
    $u = User::factory()->create();
    metricLog($u, '2026-12-15 09:00');
    metricLog($u, '2026-12-16 09:00');
    metricLog(User::factory()->create(), '2026-12-08 09:00');

    $w = app(BetaMetrics::class)->weekly();
    expect($w)->toHaveCount(8)
        ->and(end($w))->toBe(['week' => '2026-12-14', 'active' => 1, 'logs' => 2])
        ->and($w[6])->toBe(['week' => '2026-12-07', 'active' => 1, 'logs' => 1]);
});

it('serves the page to admins only, with no one\'s logs on it', function () {
    $u = signedUp('2026-12-15 08:00');
    $u->forceFill(['name' => 'Asha Secret'])->save();
    $log = metricLog($u, '2026-12-16 09:00', 'confirmed', 'voice');
    $log->forceFill(['transcript' => 'two rotis and a secret snack'])->save();

    $this->get('/admin/metrics')->assertRedirect('/admin/login');
    $this->actingAs($u)->get('/admin/metrics')->assertRedirect('/admin/login'); // not an admin

    $this->actingAs($this->admin)->get('/admin/metrics')->assertOk()
        ->assertSee('Beta metrics')->assertSee('day-30 retention')->assertSee('of meals logged by voice')
        ->assertSee('AI cost (30 days)')->assertSee('Groq tokens this month')->assertSee('per person per month')
        ->assertDontSee('secret snack')->assertDontSee('Asha Secret');
});

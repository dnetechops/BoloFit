<?php

use App\Models\User;
use Carbon\CarbonImmutable;

beforeEach(function () {
    $this->travelTo(CarbonImmutable::parse('2026-12-15T10:00:00+05:30'));
    $this->user = User::factory()->create(['timezone' => 'Asia/Kolkata']);
    $this->withToken($this->user->createToken('phone')->plainTextToken);
});

function hsMetrics(array $rows, string $source = 'healthkit'): array
{
    return ['source' => $source, 'metrics' => $rows];
}

function hsWorkout(array $o = []): array
{
    return array_merge([
        'external_id' => 'HK-RUN-1',
        'name' => 'Running',
        'started_at' => '2026-12-15T06:30:00+05:30',
        'ended_at' => '2026-12-15T07:05:30+05:30',
        'distance_km' => 5.2,
    ], $o);
}

function hsNight(array $o = []): array
{
    return array_merge([
        'external_id' => 'night-1',
        'started_at' => '2026-12-14T23:10:00+05:30',
        'ended_at' => '2026-12-15T06:40:00+05:30',
        'hours' => 7.1,
    ], $o);
}

it('upserts daily metrics by day and source: the same batch twice makes no duplicates', function () {
    $batch = hsMetrics([
        ['day' => '2026-12-14', 'steps' => 8123, 'active_kcal' => 412.5],
        ['day' => '2026-12-15', 'steps' => 2100, 'active_kcal' => 90],
    ]);

    $this->postJson('/api/v1/health-sync/daily-metrics', $batch)->assertOk()
        ->assertExactJson(['data' => ['received' => 2, 'created' => 2, 'updated' => 0]]);
    $this->postJson('/api/v1/health-sync/daily-metrics', $batch)->assertOk()
        ->assertJsonPath('data.created', 0)->assertJsonPath('data.updated', 2);

    expect($this->user->dailyMetrics()->count())->toBe(2);
});

it('updates a day in place when later syncs bring more steps', function () {
    $this->postJson('/api/v1/health-sync/daily-metrics', hsMetrics([['day' => '2026-12-15', 'steps' => 2100]]))->assertOk();
    $this->postJson('/api/v1/health-sync/daily-metrics', hsMetrics([['day' => '2026-12-15', 'steps' => 6400, 'active_kcal' => 300]]))->assertOk();

    $m = $this->user->dailyMetrics()->sole();
    expect($m->steps)->toBe(6400)->and((float) $m->active_kcal)->toBe(300.0);
});

it('keeps one row per source for the same day', function () {
    $this->postJson('/api/v1/health-sync/daily-metrics', hsMetrics([['day' => '2026-12-15', 'steps' => 10]]))->assertOk();
    $this->postJson('/api/v1/health-sync/daily-metrics', hsMetrics([['day' => '2026-12-15', 'steps' => 20]], 'health_connect'))->assertOk();

    expect($this->user->dailyMetrics()->count())->toBe(2);
});

it('dedupes workouts on external_id and stores them in UTC', function () {
    $batch = ['source' => 'healthkit', 'workouts' => [hsWorkout(), hsWorkout(['external_id' => 'HK-WALK-2', 'name' => 'Walking', 'distance_km' => null])]];

    $this->postJson('/api/v1/health-sync/workouts', $batch)->assertOk()->assertJsonPath('data.created', 2);
    $this->postJson('/api/v1/health-sync/workouts', $batch)->assertOk()
        ->assertJsonPath('data.created', 0)->assertJsonPath('data.updated', 2);

    $run = $this->user->exerciseEntries()->where('external_id', 'HK-RUN-1')->sole();
    expect($this->user->exerciseEntries()->count())->toBe(2)
        ->and($run->source)->toBe('healthkit')
        ->and($run->logged_at->toIso8601String())->toBe('2026-12-15T01:00:00+00:00')
        ->and((float) $run->duration_min)->toBe(35.5)
        ->and((float) $run->distance_km)->toBe(5.2);
});

it('does not merge the same external_id from different sources or users', function () {
    $this->postJson('/api/v1/health-sync/workouts', ['source' => 'healthkit', 'workouts' => [hsWorkout()]])->assertOk();
    $this->postJson('/api/v1/health-sync/workouts', ['source' => 'health_connect', 'workouts' => [hsWorkout()]])->assertOk()
        ->assertJsonPath('data.created', 1);

    $other = User::factory()->create();
    $this->app['auth']->forgetGuards();
    $this->withToken($other->createToken('p')->plainTextToken)
        ->postJson('/api/v1/health-sync/workouts', ['source' => 'healthkit', 'workouts' => [hsWorkout()]])
        ->assertJsonPath('data.created', 1);

    expect($this->user->exerciseEntries()->count())->toBe(2)
        ->and($other->exerciseEntries()->count())->toBe(1);
});

it('dedupes sleep on external_id; a night that grows later is updated', function () {
    $this->postJson('/api/v1/health-sync/sleep', ['source' => 'health_connect', 'sessions' => [hsNight()]])->assertOk()
        ->assertJsonPath('data.created', 1);
    $this->postJson('/api/v1/health-sync/sleep', ['source' => 'health_connect', 'sessions' => [hsNight(['ended_at' => '2026-12-15T07:10:00+05:30', 'hours' => 7.6])]])
        ->assertOk()->assertJsonPath('data.updated', 1);

    $s = $this->user->sleepEntries()->sole();
    expect((float) $s->hours)->toBe(7.6)
        ->and($s->source)->toBe('health_connect')
        ->and($s->logged_at->toIso8601String())->toBe('2026-12-15T01:40:00+00:00')
        ->and(CarbonImmutable::parse($s->started_at)->format('H:i'))->toBe('17:40');
});

it('uses the span as hours when none is sent, and never more than the span', function () {
    $this->postJson('/api/v1/health-sync/sleep', ['source' => 'healthkit', 'sessions' => [
        hsNight(['external_id' => 'a', 'hours' => null]),
        hsNight(['external_id' => 'b', 'hours' => 20, 'started_at' => '2026-12-15T01:00:00+05:30', 'ended_at' => '2026-12-15T03:00:00+05:30']),
    ]])->assertOk();

    expect($this->user->sleepEntries()->orderBy('external_id')->pluck('hours')->map(fn ($h) => (float) $h)->all())
        ->toBe([7.5, 2.0]);
});

it('validates health-sync batches', function (string $url, array $payload, string $field) {
    $this->postJson($url, $payload)->assertUnprocessable()->assertJsonValidationErrors($field);
})->with([
    'unknown source' => ['/api/v1/health-sync/daily-metrics', hsMetrics([['day' => '2026-12-15', 'steps' => 1]], 'fitbit'), 'source'],
    'empty batch' => ['/api/v1/health-sync/daily-metrics', hsMetrics([]), 'metrics'],
    'bad day' => ['/api/v1/health-sync/daily-metrics', hsMetrics([['day' => '15/12/2026', 'steps' => 1]]), 'metrics.0.day'],
    'future day' => ['/api/v1/health-sync/daily-metrics', hsMetrics([['day' => '2027-01-01', 'steps' => 1]]), 'metrics.0.day'],
    'same day twice' => ['/api/v1/health-sync/daily-metrics', hsMetrics([['day' => '2026-12-15'], ['day' => '2026-12-15']]), 'metrics.0.day'],
    'negative steps' => ['/api/v1/health-sync/daily-metrics', hsMetrics([['day' => '2026-12-15', 'steps' => -1]]), 'metrics.0.steps'],
    'too many days' => ['/api/v1/health-sync/daily-metrics', hsMetrics(array_fill(0, 63, ['day' => '2026-12-15'])), 'metrics'],
    'workout without id' => ['/api/v1/health-sync/workouts', ['source' => 'healthkit', 'workouts' => [hsWorkout(['external_id' => null])]], 'workouts.0.external_id'],
    'workout ends first' => ['/api/v1/health-sync/workouts', ['source' => 'healthkit', 'workouts' => [hsWorkout(['ended_at' => '2026-12-15T06:00:00+05:30'])]], 'workouts.0.ended_at'],
    'workout in the future' => ['/api/v1/health-sync/workouts', ['source' => 'healthkit', 'workouts' => [hsWorkout(['started_at' => '2026-12-16T06:00:00+05:30', 'ended_at' => '2026-12-16T07:00:00+05:30'])]], 'workouts.0.ended_at'],
    'sleep over 24 h' => ['/api/v1/health-sync/sleep', ['source' => 'healthkit', 'sessions' => [hsNight(['started_at' => '2026-12-13T06:00:00+05:30'])]], 'sessions.0.ended_at'],
    'sleep not a date' => ['/api/v1/health-sync/sleep', ['source' => 'healthkit', 'sessions' => [hsNight(['started_at' => 'last night'])]], 'sessions.0.started_at'],
]);

it('requires a token for health sync', function () {
    $this->app['auth']->forgetGuards();
    $this->withHeaders(['Authorization' => ''])
        ->postJson('/api/v1/health-sync/daily-metrics', hsMetrics([['day' => '2026-12-15']]))
        ->assertUnauthorized();
});

it('stores distance, floors and heart numbers; dashboard and week merge sources without mixing HRV', function () {
    $this->postJson('/api/v1/health-sync/daily-metrics', hsMetrics([
        ['day' => '2026-12-15', 'steps' => 6400, 'distance_km' => 4.82, 'floors' => 7, 'resting_hr' => 58, 'avg_hr' => 74, 'hrv_ms' => 41.3],
    ]))->assertOk();
    // A second source with fewer steps and its own heart numbers: counts take the max, heart stays with the busiest source.
    $this->postJson('/api/v1/health-sync/daily-metrics', hsMetrics([
        ['day' => '2026-12-15', 'steps' => 3000, 'distance_km' => 5.1, 'floors' => 2, 'resting_hr' => 61, 'hrv_ms' => 22],
    ], 'health_connect'))->assertOk();

    $this->getJson('/api/v1/dashboard/today')->assertOk()
        ->assertJsonPath('data.distance_km', 5.1)
        ->assertJsonPath('data.floors', 7)
        ->assertJsonPath('data.resting_hr', 58)
        ->assertJsonPath('data.avg_hr', 74)
        ->assertJsonPath('data.hrv_ms', 41.3)
        ->assertJsonPath('data.hrv_method', 'sdnn');

    $week = $this->getJson('/api/v1/weeks/2026-12-15')->assertOk();
    $day = collect($week->json('data.days'))->firstWhere('date', '2026-12-15');
    expect($day['resting_hr'])->toBe(58)->and($day['distance_km'])->toEqual(5.1)
        ->and($week->json('data.averages.resting_hr'))->toEqual(58);
});

it('leaves the new fields null for a phone without a watch', function () {
    $this->postJson('/api/v1/health-sync/daily-metrics', hsMetrics([['day' => '2026-12-15', 'steps' => 100]], 'health_connect'))->assertOk();

    $this->getJson('/api/v1/dashboard/today')->assertOk()
        ->assertJsonPath('data.resting_hr', null)->assertJsonPath('data.hrv_ms', null)
        ->assertJsonPath('data.hrv_method', null)->assertJsonPath('data.distance_km', null);
});

it('syncs scale weight and body fat into the history; a typed weight that day wins', function () {
    $body = fn (array $rows) => ['source' => 'health_connect', 'measurements' => $rows];

    $this->postJson('/api/v1/health-sync/body', $body([
        ['day' => '2026-12-14', 'weight_kg' => 71.42, 'body_fat_pct' => 22.5],
        ['day' => '2026-12-15', 'weight_kg' => 71.1],
    ]))->assertOk()->assertExactJson(['data' => ['received' => 3, 'created' => 3, 'updated' => 0]]);
    // Same batch again: updates, no duplicates.
    $this->postJson('/api/v1/health-sync/body', $body([['day' => '2026-12-15', 'weight_kg' => 70.9]]))
        ->assertOk()->assertJsonPath('data.updated', 1);

    expect((float) $this->user->fresh()->weight_kg)->toBe(70.9);
    $this->getJson('/api/v1/body-measurements?kind=body_fat')->assertOk()
        ->assertJsonPath('data.0.value', 22.5)->assertJsonPath('data.0.unit', '%')
        ->assertJsonPath('data.0.source', 'health_connect');

    // The user types a weight for the 15th; the scale's next sync must not replace it.
    $this->postJson('/api/v1/body-measurements', ['kind' => 'weight', 'value' => 72, 'measured_on' => '2026-12-15'])->assertSuccessful();
    $this->postJson('/api/v1/health-sync/body', $body([['day' => '2026-12-15', 'weight_kg' => 69.0]]))->assertOk();
    $w = $this->getJson('/api/v1/body-measurements?kind=weight')->json('data');
    expect(collect($w)->firstWhere('measured_on', '2026-12-15'))->toMatchArray(['value' => 72, 'source' => 'manual']);
});

it('validates body sync rows', function (array $row, string $field) {
    $this->postJson('/api/v1/health-sync/body', ['source' => 'healthkit', 'measurements' => [$row]])
        ->assertUnprocessable()->assertJsonValidationErrors("measurements.0.$field");
})->with([
    'weight too low' => [['day' => '2026-12-15', 'weight_kg' => 5], 'weight_kg'],
    'body fat as a fraction' => [['day' => '2026-12-15', 'body_fat_pct' => 0.22], 'body_fat_pct'],
    'future day' => [['day' => '2026-12-30', 'weight_kg' => 70], 'day'],
]);

it('rejects impossible heart numbers', function () {
    $this->postJson('/api/v1/health-sync/daily-metrics', hsMetrics([['day' => '2026-12-15', 'avg_hr' => 400]]))
        ->assertUnprocessable()->assertJsonValidationErrors('metrics.0.avg_hr');
});

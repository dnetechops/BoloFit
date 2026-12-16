<?php

use App\Models\User;
use App\Models\VitalReading;
use Carbon\CarbonImmutable;

beforeEach(function () {
    $this->travelTo(CarbonImmutable::parse('2026-12-15T10:00:00+05:30'));
    $this->user = User::factory()->create(['timezone' => 'Asia/Kolkata']);
    $this->withToken($this->user->createToken('phone')->plainTextToken);
});

function vitals(array $rows, string $source = 'healthkit'): array
{
    return ['source' => $source, 'readings' => $rows];
}

function bpReading(array $o = []): array
{
    return array_merge(['external_id' => 'bp-1', 'kind' => 'bp', 'value' => 128, 'value2' => 82,
        'measured_at' => '2026-12-15T08:05:00+05:30'], $o);
}

function grantVitals($test): void
{
    $test->postJson('/api/v1/health-profile/consent', ['purpose' => 'vitals', 'accept' => true, 'adult' => true])->assertCreated()
        ->assertJsonPath('data.purpose', 'vitals')->assertJsonPath('data.granted', true);
}

it('refuses vitals without the vitals consent; lab consent does not count', function () {
    $this->postJson('/api/v1/health-sync/vitals', vitals([bpReading()]))
        ->assertForbidden()->assertJsonPath('code', 'health_consent_required');
    $this->getJson('/api/v1/vitals')->assertForbidden();

    $this->postJson('/api/v1/health-profile/consent', ['accept' => true, 'adult' => true])->assertCreated()
        ->assertJsonPath('data.purpose', 'lab_results');
    $this->getJson('/api/v1/vitals')->assertForbidden();
    $this->getJson('/api/v1/health-profile/consent?purpose=vitals')->assertOk()->assertJsonPath('data.granted', false);
    expect(VitalReading::count())->toBe(0);
});

it('syncs readings idempotently, in UTC, and lists them raw with units', function () {
    grantVitals($this);
    $batch = vitals([
        bpReading(),
        ['external_id' => 'g-1', 'kind' => 'glucose', 'value' => 104, 'measured_at' => '2026-12-15T07:30:00+05:30'],
        ['external_id' => 'spo2-2026-12-14', 'kind' => 'spo2', 'value' => 96.5, 'measured_at' => '2026-12-14T23:59:00+05:30'],
    ]);
    $this->postJson('/api/v1/health-sync/vitals', $batch)->assertOk()
        ->assertExactJson(['data' => ['received' => 3, 'created' => 3, 'updated' => 0]]);
    $this->postJson('/api/v1/health-sync/vitals', $batch)->assertOk()->assertJsonPath('data.updated', 3);

    expect(VitalReading::where('external_id', 'bp-1')->sole()->measured_at->toIso8601String())->toBe('2026-12-15T02:35:00+00:00');

    $this->getJson('/api/v1/vitals?kind=bp')->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.value', 128)->assertJsonPath('data.0.value2', 82)
        ->assertJsonPath('data.0.unit', 'mmHg')
        ->assertJsonPath('data.0.measured_at', '2026-12-15T08:05:00+05:30')
        ->assertJsonMissingPath('data.0.flag');
    // Newest first, all kinds.
    $this->getJson('/api/v1/vitals')->assertOk()->assertJsonPath('data.*.kind', ['bp', 'glucose', 'spo2']);
});

it('withdrawing the vitals consent erases every reading and keeps lab results', function () {
    grantVitals($this);
    $this->postJson('/api/v1/health-sync/vitals', vitals([bpReading()]))->assertOk();

    $this->deleteJson('/api/v1/health-profile/consent?purpose=vitals')->assertNoContent();

    expect(VitalReading::count())->toBe(0);
    $this->getJson('/api/v1/vitals')->assertForbidden();
    $this->getJson('/api/v1/health-profile/consent?purpose=vitals')->assertJsonPath('data.granted', false);
});

it('only shows my own vitals', function () {
    grantVitals($this);
    $other = User::factory()->create();
    VitalReading::create(['user_id' => $other->id, 'kind' => 'glucose', 'value' => 99, 'measured_at' => now(),
        'source' => 'healthkit', 'external_id' => 'x']);

    $this->getJson('/api/v1/vitals')->assertOk()->assertJsonCount(0, 'data');
});

it('validates readings', function (array $row, string $field) {
    grantVitals($this);
    $this->postJson('/api/v1/health-sync/vitals', vitals([$row]))
        ->assertUnprocessable()->assertJsonValidationErrors("readings.0.$field");
})->with([
    'unknown kind' => [bpReading(['kind' => 'cholesterol']), 'kind'],
    'BP without diastolic' => [bpReading(['value2' => null]), 'value2'],
    'second value on glucose' => [['external_id' => 'g', 'kind' => 'glucose', 'value' => 100, 'value2' => 5, 'measured_at' => '2026-12-15T07:00:00+05:30'], 'value2'],
    'SpO2 as a fraction' => [['external_id' => 's', 'kind' => 'spo2', 'value' => 0.97, 'measured_at' => '2026-12-15T07:00:00+05:30'], 'value'],
    'temperature in Fahrenheit' => [['external_id' => 't', 'kind' => 'body_temp', 'value' => 98.6, 'measured_at' => '2026-12-15T07:00:00+05:30'], 'value'],
    'future' => [bpReading(['measured_at' => '2026-12-16T08:00:00+05:30']), 'measured_at'],
]);

it('rejects an unknown consent purpose', function () {
    $this->postJson('/api/v1/health-profile/consent', ['purpose' => 'genome', 'accept' => true, 'adult' => true])
        ->assertUnprocessable()->assertJsonValidationErrors('purpose');
    $this->postJson('/api/v1/health-profile/consent', ['purpose' => 'vitals', 'accept' => false, 'adult' => true])
        ->assertUnprocessable()->assertJsonValidationErrors(['accept' => 'Tick the box to agree to how we use your vitals.']);
});

it('includes vitals in the data export', function () {
    grantVitals($this);
    $this->postJson('/api/v1/health-sync/vitals', vitals([bpReading()]))->assertOk();

    $this->getJson('/api/v1/me/export')->assertOk()
        ->assertJsonPath('data.vital_readings.0.kind', 'bp')
        ->assertJsonPath('data.vital_readings.0.value2', 82);
});

it('needs a token', function () {
    $this->app['auth']->forgetGuards();
    $this->withToken('nope')->getJson('/api/v1/vitals')->assertUnauthorized();
});

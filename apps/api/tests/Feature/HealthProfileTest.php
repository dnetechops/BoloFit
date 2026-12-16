<?php

use App\Models\BodyMeasurement;
use App\Models\HealthConsent;
use App\Models\LabResult;
use App\Models\User;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\DB;

beforeEach(function () {
    $this->travelTo(CarbonImmutable::parse('2026-12-18T10:00:00+05:30'));
    $this->user = User::factory()->create(['timezone' => 'Asia/Kolkata', 'weight_kg' => 70]);
    $this->withToken($this->user->createToken('phone')->plainTextToken);
});

function consent(): void
{
    test()->postJson('/api/v1/health-profile/consent', ['accept' => true, 'adult' => true])->assertCreated();
}

function vitD(array $over = []): array
{
    return array_merge(['marker' => 'vitamin_d', 'value' => 18, 'unit' => 'ng/mL', 'taken_on' => '2026-12-10', 'ref_low' => 30, 'ref_high' => 100, 'lab_name' => 'City Lab'], $over);
}

// Catalog -------------------------------------------------------------------

it('lists the lab tests with their units and no normal ranges', function () {
    $this->getJson('/api/v1/biomarkers')->assertOk()
        ->assertJsonFragment(['key' => 'vitamin_b12', 'name' => 'Vitamin B12', 'standard_unit' => 'pg/mL', 'units' => ['pg/mL', 'pmol/L']])
        ->assertJsonFragment(['key' => 'fasting_glucose', 'units' => ['mg/dL', 'mmol/L']])
        ->assertJsonMissingPath('data.0.ref_low');
});

// Consent -------------------------------------------------------------------

it('needs consent before any lab result is read or written', function () {
    $this->getJson('/api/v1/health-profile/consent')->assertOk()
        ->assertJsonPath('data.granted', false)->assertJsonPath('data.current_version', '2026-12-18');
    $this->getJson('/api/v1/lab-results')->assertForbidden()->assertJsonPath('code', 'health_consent_required');
    $this->postJson('/api/v1/lab-results', vitD())->assertForbidden();
});

it('requires both boxes ticked to consent', function () {
    $this->postJson('/api/v1/health-profile/consent', ['accept' => true])->assertUnprocessable()->assertJsonValidationErrors('adult');
    $this->postJson('/api/v1/health-profile/consent', ['accept' => false, 'adult' => true])->assertUnprocessable()->assertJsonValidationErrors('accept');
    expect(HealthConsent::count())->toBe(0);
});

it('records consent with its policy version, once', function () {
    consent();
    $this->postJson('/api/v1/health-profile/consent', ['accept' => true, 'adult' => true])->assertCreated();

    expect(HealthConsent::count())->toBe(1);
    $this->getJson('/api/v1/health-profile/consent')
        ->assertJsonPath('data.granted', true)
        ->assertJsonPath('data.policy_version', '2026-12-18');
});

it('withdrawing consent erases every lab result but keeps proof of the consent', function () {
    consent();
    $this->postJson('/api/v1/lab-results', vitD())->assertCreated();
    $this->postJson('/api/v1/lab-results', vitD(['marker' => 'vitamin_b12', 'value' => 150, 'unit' => 'pg/mL']))->assertCreated();

    $this->deleteJson('/api/v1/health-profile/consent')->assertNoContent();

    expect(LabResult::count())->toBe(0)
        ->and(HealthConsent::first()->withdrawn_at)->not->toBeNull();
    $this->getJson('/api/v1/lab-results')->assertForbidden();
    // Consenting again starts from empty.
    consent();
    $this->getJson('/api/v1/lab-results')->assertOk()->assertJsonCount(0, 'data');
    expect(HealthConsent::count())->toBe(2);
});

// Lab results ---------------------------------------------------------------

it('saves a result as printed and flags it only against the lab\'s own range', function () {
    consent();
    $this->postJson('/api/v1/lab-results', vitD())->assertCreated()
        ->assertJsonPath('data.value', 18)
        ->assertJsonPath('data.unit', 'ng/mL')
        ->assertJsonPath('data.flag', 'below')
        ->assertJsonPath('data.taken_on', '2026-12-10')
        ->assertJsonPath('data.lab_name', 'City Lab');

    $this->postJson('/api/v1/lab-results', vitD(['value' => 45]))->assertJsonPath('data.flag', 'within');
    $this->postJson('/api/v1/lab-results', vitD(['value' => 120]))->assertJsonPath('data.flag', 'above');
    $this->postJson('/api/v1/lab-results', vitD(['ref_low' => null, 'ref_high' => null]))->assertJsonPath('data.flag', null);
});

it('converts SI units for charts (Canada prints mmol/L, pmol/L)', function () {
    consent();
    $this->postJson('/api/v1/lab-results', ['marker' => 'vitamin_d', 'value' => 75, 'unit' => 'nmol/L', 'taken_on' => '2026-12-10'])
        ->assertCreated()->assertJsonPath('data.value', 75)->assertJsonPath('data.standard_unit', 'ng/mL');
    $this->postJson('/api/v1/lab-results', ['marker' => 'fasting_glucose', 'value' => 5.5, 'unit' => 'mmol/L', 'taken_on' => '2026-12-10'])
        ->assertCreated();

    expect(LabResult::where('marker', 'vitamin_d')->value('value_std'))->toEqualWithDelta(30.05, 0.01)
        ->and(LabResult::where('marker', 'fasting_glucose')->value('value_std'))->toEqualWithDelta(99.09, 0.01);
});

it('rejects bad lab input', function (array $over, string $field) {
    consent();
    $this->postJson('/api/v1/lab-results', vitD($over))->assertUnprocessable()->assertJsonValidationErrors($field);
})->with([
    'unknown test' => [['marker' => 'unicorn'], 'marker'],
    'wrong unit for the test' => [['unit' => 'mg/dL'], 'unit'],
    'zero value' => [['value' => 0], 'value'],
    'future date' => [['taken_on' => '2027-01-30'], 'taken_on'],
    'range upside down' => [['ref_low' => 100, 'ref_high' => 30], 'ref_high'],
    'long note' => [['note' => str_repeat('a', 501)], 'note'],
]);

it('lists newest first, filters by test, and edits and deletes', function () {
    consent();
    $old = $this->postJson('/api/v1/lab-results', vitD(['taken_on' => '2026-06-01', 'value' => 12]))->json('data.id');
    $new = $this->postJson('/api/v1/lab-results', vitD())->json('data.id');
    $this->postJson('/api/v1/lab-results', vitD(['marker' => 'ferritin', 'value' => 9, 'unit' => 'ng/mL']));

    $this->getJson('/api/v1/lab-results?marker=vitamin_d')->assertOk()
        ->assertJsonCount(2, 'data')->assertJsonPath('data.*.id', [$new, $old]);
    $this->getJson('/api/v1/lab-results')->assertJsonCount(3, 'data');

    $this->patchJson("/api/v1/lab-results/{$new}", ['value' => 31, 'note' => 'after 8 weeks of supplements'])->assertOk()
        ->assertJsonPath('data.value', 31)->assertJsonPath('data.flag', 'within')
        ->assertJsonPath('data.note', 'after 8 weeks of supplements');
    $this->patchJson("/api/v1/lab-results/{$new}", ['unit' => 'nmol/L'])->assertOk();
    expect(LabResult::find($new)->value_std)->toEqualWithDelta(12.42, 0.01);
    $this->patchJson("/api/v1/lab-results/{$new}", ['unit' => 'mg/dL'])->assertUnprocessable()->assertJsonValidationErrors('unit');
    $this->patchJson("/api/v1/lab-results/{$new}", ['marker' => 'ferritin'])->assertUnprocessable()->assertJsonValidationErrors('unit');

    $this->deleteJson("/api/v1/lab-results/{$old}")->assertNoContent();
    expect(LabResult::find($old))->toBeNull();
});

it('encrypts the free-text note at rest', function () {
    consent();
    $this->postJson('/api/v1/lab-results', vitD(['note' => 'doctor said retest']))->assertCreated();

    expect(DB::table('lab_results')->value('note'))->not->toContain('retest');
});

it('never shows or touches another user\'s results', function () {
    $other = User::factory()->create();
    HealthConsent::create(['user_id' => $other->id, 'purpose' => 'lab_results', 'policy_version' => 'x', 'granted_at' => now()]);
    $theirs = LabResult::create(['user_id' => $other->id, 'marker' => 'iron', 'value' => 50, 'unit' => 'µg/dL', 'value_std' => 50, 'taken_on' => '2026-12-01']);
    consent();

    $this->getJson('/api/v1/lab-results')->assertJsonCount(0, 'data');
    $this->patchJson("/api/v1/lab-results/{$theirs->id}", ['value' => 1])->assertNotFound();
    $this->deleteJson("/api/v1/lab-results/{$theirs->id}")->assertNotFound();
    // Withdrawing my consent leaves theirs alone.
    $this->deleteJson('/api/v1/health-profile/consent')->assertNoContent();
    expect(LabResult::find($theirs->id))->not->toBeNull();
});

// Weight history ------------------------------------------------------------

it('records weight per local day, replaces the same day, and mirrors the newest into the profile', function () {
    $this->postJson('/api/v1/body-measurements', ['kind' => 'weight', 'value' => 69.4, 'measured_on' => '2026-12-01'])
        ->assertCreated()->assertJsonPath('data.value', 69.4)->assertJsonPath('data.unit', 'kg');
    $this->postJson('/api/v1/body-measurements', ['kind' => 'weight', 'value' => 68.9])
        ->assertCreated()->assertJsonPath('data.measured_on', '2026-12-18');
    $this->postJson('/api/v1/body-measurements', ['kind' => 'weight', 'value' => 68.5])->assertOk();

    expect(BodyMeasurement::count())->toBe(2)
        ->and($this->user->refresh()->weight_kg)->toBe(68.5);
    $this->getJson('/api/v1/body-measurements?kind=weight')->assertOk()
        ->assertJsonPath('data.*.measured_on', ['2026-12-01', '2026-12-18'])
        ->assertJsonPath('data.*.value', [69.4, 68.5]);

    // Backfilling an older day doesn't move the profile.
    $this->postJson('/api/v1/body-measurements', ['kind' => 'weight', 'value' => 72, 'measured_on' => '2026-11-01'])->assertCreated();
    expect($this->user->refresh()->weight_kg)->toBe(68.5);
});

it('accepts pounds and inches, stores metric', function () {
    $this->postJson('/api/v1/body-measurements', ['kind' => 'weight', 'value' => 154, 'unit' => 'lb'])
        ->assertCreated()->assertJsonPath('data.value', 69.85);
    $this->postJson('/api/v1/body-measurements', ['kind' => 'waist', 'value' => 32, 'unit' => 'in'])
        ->assertCreated()->assertJsonPath('data.value', 81.28)->assertJsonPath('data.unit', 'cm');
    expect($this->user->refresh()->weight_kg)->toBe(69.9, 'the profile keeps one decimal');
});

it('rejects bad measurements', function (array $body, string $field) {
    $this->postJson('/api/v1/body-measurements', $body)->assertUnprocessable()->assertJsonValidationErrors($field);
})->with([
    'unknown kind' => [['kind' => 'height', 'value' => 170], 'kind'],
    'too heavy' => [['kind' => 'weight', 'value' => 900, 'unit' => 'lb'], 'value'],
    'too light' => [['kind' => 'weight', 'value' => 5], 'value'],
    'wrong unit' => [['kind' => 'weight', 'value' => 70, 'unit' => 'in'], 'unit'],
    'future' => [['kind' => 'weight', 'value' => 70, 'measured_on' => '2027-02-01'], 'measured_on'],
]);

it('limits the list to recent days and deletes, re-syncing the profile', function () {
    $a = $this->postJson('/api/v1/body-measurements', ['kind' => 'weight', 'value' => 75, 'measured_on' => '2025-01-01'])->json('data.id');
    $b = $this->postJson('/api/v1/body-measurements', ['kind' => 'weight', 'value' => 70, 'measured_on' => '2026-12-10'])->json('data.id');

    $this->getJson('/api/v1/body-measurements?kind=weight&days=90')->assertJsonCount(1, 'data');

    $this->deleteJson("/api/v1/body-measurements/{$b}")->assertNoContent();
    expect($this->user->refresh()->weight_kg)->toBe(75.0);
    $this->deleteJson("/api/v1/body-measurements/{$a}")->assertNoContent();
    expect($this->user->refresh()->weight_kg)->toBe(75.0, 'no history left: profile keeps its value');

    $theirs = BodyMeasurement::create(['user_id' => User::factory()->create()->id, 'kind' => 'weight', 'value' => 50, 'measured_on' => '2026-12-01']);
    $this->deleteJson("/api/v1/body-measurements/{$theirs->id}")->assertNotFound();
});

it('a weight saved in the profile starts the history', function () {
    $this->patchJson('/api/v1/me', ['weight_kg' => 71.2])->assertOk();
    $this->patchJson('/api/v1/me', ['name' => 'Asha'])->assertOk();

    expect(BodyMeasurement::count())->toBe(1)
        ->and(BodyMeasurement::first()->measured_on->toDateString())->toBe('2026-12-18')
        ->and(BodyMeasurement::first()->value)->toBe(71.2);
});

// Export, delete, auth ------------------------------------------------------

it('exports and deletes the health profile with the account', function () {
    consent();
    $this->postJson('/api/v1/lab-results', vitD(['note' => 'retest in March']));
    $this->postJson('/api/v1/body-measurements', ['kind' => 'weight', 'value' => 69]);

    $this->getJson('/api/v1/me/export')->assertOk()
        ->assertJsonPath('data.lab_results.0.marker', 'vitamin_d')
        ->assertJsonPath('data.lab_results.0.note', 'retest in March')
        ->assertJsonPath('data.body_measurements.0.value', 69)
        ->assertJsonPath('data.health_consents.0.policy_version', '2026-12-18');

    $this->deleteJson('/api/v1/me', ['password' => 'password'])->assertNoContent();
    expect(LabResult::count() + BodyMeasurement::count() + HealthConsent::count())->toBe(0);
});

it('requires a token for every health route', function (string $method, string $uri) {
    $this->app['auth']->forgetGuards();
    $this->withHeaders(['Authorization' => ''])->json($method, $uri)->assertUnauthorized();
})->with([
    ['GET', '/api/v1/biomarkers'],
    ['GET', '/api/v1/health-profile/consent'],
    ['POST', '/api/v1/health-profile/consent'],
    ['DELETE', '/api/v1/health-profile/consent'],
    ['GET', '/api/v1/lab-results'],
    ['POST', '/api/v1/lab-results'],
    ['GET', '/api/v1/body-measurements'],
    ['POST', '/api/v1/body-measurements'],
]);

it('backfills existing profile weights as the first history point', function () {
    $migration = require database_path('migrations/2026_12_18_000001_create_health_profile_tables.php');
    $migration->down();
    $other = User::factory()->create(['weight_kg' => null]);
    $migration->up();

    $m = BodyMeasurement::where('user_id', $this->user->id)->sole();
    expect($m->value)->toBe(70.0)
        ->and($m->measured_on->toDateString())->toBe($this->user->updated_at->toDateString())
        ->and(BodyMeasurement::where('user_id', $other->id)->exists())->toBeFalse();
});

it('marks results read from a scanned report, and keeps the source on edit', function () {
    consent();
    $id = $this->postJson('/api/v1/lab-results', vitD(['source' => 'scan']))->assertCreated()
        ->assertJsonPath('data.source', 'scan')->json('data.id');
    $this->postJson('/api/v1/lab-results', vitD(['marker' => 'ferritin', 'unit' => 'ng/mL']))->assertCreated()
        ->assertJsonPath('data.source', 'manual');
    $this->postJson('/api/v1/lab-results', vitD(['source' => 'healthkit']))->assertUnprocessable()->assertJsonValidationErrors('source');

    $this->patchJson("/api/v1/lab-results/{$id}", ['value' => 19, 'source' => 'manual'])->assertOk()
        ->assertJsonPath('data.source', 'scan');
});

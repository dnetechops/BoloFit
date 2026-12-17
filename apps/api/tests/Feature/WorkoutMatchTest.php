<?php

use App\Models\ExerciseEntry;
use App\Models\User;
use App\Services\Diary\WorkoutMatcher;
use Carbon\CarbonImmutable;

beforeEach(function () {
    $this->travelTo(CarbonImmutable::parse('2026-12-15T20:00:00+05:30'));
    $this->user = User::factory()->create(['timezone' => 'Asia/Kolkata']);
    $this->withToken($this->user->createToken('phone')->plainTextToken);
});

function wmEntry(User $u, string $name, string $at, ?float $min, string $source = 'voice', ?string $ext = null): ExerciseEntry
{
    return $u->exerciseEntries()->create([
        'name' => $name,
        'logged_at' => CarbonImmutable::parse($at)->utc(),
        'duration_min' => $min,
        'source' => $source,
        'external_id' => $ext ?? ($source === 'voice' ? null : 'ext-'.uniqid()),
    ]);
}

it('names map to activity families; unknown names only match themselves', function () {
    expect(WorkoutMatcher::family('Running'))->toBe('run')
        ->and(WorkoutMatcher::family('morning jog'))->toBe('run')
        ->and(WorkoutMatcher::family('Traditional strength training'))->toBe('strength')
        ->and(WorkoutMatcher::family('gym'))->toBe('strength')
        ->and(WorkoutMatcher::family('Biking'))->toBe('cycle')
        ->and(WorkoutMatcher::family('Cycling'))->toBe('cycle')
        ->and(WorkoutMatcher::family('Kabaddi'))->toBe('name:kabaddi');
});

it('a spoken run that the watch also recorded counts once, on Day, Today and Week', function () {
    $synced = wmEntry($this->user, 'Running', '2026-12-15T06:30:00+05:30', 35.5, 'healthkit');
    $voice = wmEntry($this->user, 'running', '2026-12-15T07:20:00+05:30', 30);
    wmEntry($this->user, 'yoga', '2026-12-15T18:00:00+05:30', 20);

    $day = $this->getJson('/api/v1/days/2026-12-15')->assertOk();
    expect($day->json('data.totals.exercise_min'))->toEqual(55.5);
    $rows = collect($day->json('data.exercises'))->keyBy('id');
    expect($rows[$voice->id]['matched_to'])->toBe($synced->id)
        ->and($rows[$synced->id]['matched_to'])->toBeNull()
        ->and($rows)->toHaveCount(3, 'nothing is hidden or deleted');

    $this->getJson('/api/v1/dashboard/today')->assertOk()
        ->assertJsonPath('data.exercises.1.matched_to', $synced->id);

    $week = collect($this->getJson('/api/v1/weeks/2026-12-15')->json('data.days'))->keyBy('date');
    expect($week['2026-12-15']['exercise_min'])->toEqual(55.5);
    expect(ExerciseEntry::count())->toBe(3);
});

it('does not match a different activity, a far-off time, or a very different length', function () {
    wmEntry($this->user, 'Running', '2026-12-15T06:30:00+05:30', 30, 'healthkit');
    wmEntry($this->user, 'walk', '2026-12-15T06:40:00+05:30', 30);      // other kind
    wmEntry($this->user, 'run', '2026-12-15T09:00:00+05:30', 30);       // 2 h after it ended
    wmEntry($this->user, 'run', '2026-12-15T06:35:00+05:30', 90);       // 3x as long

    $day = $this->getJson('/api/v1/days/2026-12-15')->assertOk();
    expect(collect($day->json('data.exercises'))->pluck('matched_to')->filter())->toBeEmpty()
        ->and($day->json('data.totals.exercise_min'))->toEqual(180);
});

it('one synced workout absorbs one entry: the closest; a second gym session still counts', function () {
    $synced = wmEntry($this->user, 'Traditional strength training', '2026-12-15T07:00:00+05:30', 45, 'health_connect');
    $near = wmEntry($this->user, 'gym', '2026-12-15T07:05:00+05:30', 45);
    $far = wmEntry($this->user, 'weights', '2026-12-15T07:50:00+05:30', 40);

    $rows = collect($this->getJson('/api/v1/days/2026-12-15')->json('data.exercises'))->keyBy('id');
    expect($rows[$near->id]['matched_to'])->toBe($synced->id)
        ->and($rows[$far->id]['matched_to'])->toBeNull();
});

it('a logged entry with no duration matches on kind and time alone', function () {
    $synced = wmEntry($this->user, 'Swimming', '2026-12-15T17:00:00+05:30', 40, 'healthkit');
    $voice = wmEntry($this->user, 'swim', '2026-12-15T17:50:00+05:30', null);

    $rows = collect($this->getJson('/api/v1/days/2026-12-15')->json('data.exercises'))->keyBy('id');
    expect($rows[$voice->id]['matched_to'])->toBe($synced->id);
});

it('export keeps every entry raw, with no matching applied', function () {
    wmEntry($this->user, 'Running', '2026-12-15T06:30:00+05:30', 30, 'healthkit');
    wmEntry($this->user, 'run', '2026-12-15T07:00:00+05:30', 30);
    $this->user->forceFill(['password' => bcrypt('secret-pass-1')])->save();

    $export = $this->getJson('/api/v1/me/export')->assertOk();
    expect(collect($export->json('data.exercises'))->pluck('matched_to')->filter())->toBeEmpty()
        ->and($export->json('data.exercises'))->toHaveCount(2);
});

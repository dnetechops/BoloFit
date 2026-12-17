<?php

use App\Models\User;

it('creates load-test accounts with tokens and deletes only those', function () {
    $real = User::factory()->create(['email' => 'asha@example.com']);
    $out = tempnam(sys_get_temp_dir(), 'lt');

    $this->artisan('loadtest:users', ['count' => 3, '--out' => $out])->assertSuccessful();
    expect(json_decode(file_get_contents($out), true)['tokens'])->toHaveCount(3)
        ->and(User::where('email', 'like', '%@loadtest.invalid')->count())->toBe(3);

    $this->artisan('loadtest:users', ['--delete' => true])->assertSuccessful();
    expect(User::where('email', 'like', '%@loadtest.invalid')->count())->toBe(0)
        ->and($real->fresh())->not->toBeNull();
    @unlink($out);
});

it('refuses to run in production', function () {
    app()->detectEnvironment(fn () => 'production');
    $this->artisan('loadtest:users', ['count' => 1])->assertFailed();
    expect(User::count())->toBe(0);
});

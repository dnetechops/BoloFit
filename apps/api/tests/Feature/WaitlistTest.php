<?php

use App\Models\WaitlistSignup;
use Illuminate\Support\Facades\RateLimiter;

beforeEach(fn () => RateLimiter::clear('waitlist:min:127.0.0.1'));

it('adds an email to the waitlist and sends them back to the form they used', function () {
    $this->post('/waitlist', ['email' => '  Priya@Example.COM ', 'platform' => 'android', 'source' => 'hero'])
        ->assertRedirect(route('home', ['waitlist' => 'joined']).'#join');

    $signup = WaitlistSignup::sole();
    expect($signup->email)->toBe('priya@example.com')
        ->and($signup->platform)->toBe('android')
        ->and($signup->source)->toBe('hero')
        ->and($signup->consented_at)->not->toBeNull();
});

it('defaults the platform to both and returns cta signups to the cta', function () {
    $this->post('/waitlist', ['email' => 'a@example.com', 'source' => 'cta'])
        ->assertRedirect(route('home', ['waitlist' => 'joined']).'#download');

    expect(WaitlistSignup::sole()->platform)->toBe('both');
});

it('is idempotent and does not reveal whether an email was already on the list', function () {
    $this->post('/waitlist', ['email' => 'a@example.com', 'platform' => 'iphone', 'source' => 'hero']);
    $first = WaitlistSignup::sole();

    $this->post('/waitlist', ['email' => 'A@example.com', 'platform' => 'android', 'source' => 'cta'])
        ->assertRedirect(route('home', ['waitlist' => 'joined']).'#download');

    $again = WaitlistSignup::sole();
    expect($again->platform)->toBe('android')
        ->and($again->source)->toBe('hero')
        ->and($again->consented_at->equalTo($first->consented_at))->toBeTrue();
});

it('sends bad input back to the form without storing anything', function (array $payload) {
    $this->post('/waitlist', $payload + ['source' => 'hero'])
        ->assertRedirect(route('home', ['waitlist' => 'invalid']).'#join');

    expect(WaitlistSignup::count())->toBe(0);
})->with([
    'missing email' => [[]],
    'not an email' => [['email' => 'not-an-email']],
    'too long' => [['email' => str_repeat('a', 250).'@example.com']],
    'unknown platform' => [['email' => 'a@example.com', 'platform' => 'windows-phone']],
]);

it('quietly drops honeypot submissions', function () {
    $this->post('/waitlist', ['email' => 'bot@example.com', 'website' => 'http://spam.example', 'source' => 'cta'])
        ->assertRedirect(route('home', ['waitlist' => 'joined']).'#download');

    expect(WaitlistSignup::count())->toBe(0);
});

it('rate limits per IP and answers with a friendly redirect', function () {
    foreach (range(1, 5) as $i) {
        $this->post('/waitlist', ['email' => "u{$i}@example.com", 'source' => 'hero'])->assertRedirect();
    }

    $this->post('/waitlist', ['email' => 'u6@example.com', 'source' => 'hero'])
        ->assertRedirect(route('home', ['waitlist' => 'busy']).'#join');
    expect(WaitlistSignup::count())->toBe(5);
});

it('needs no session or CSRF token and sets no cookies', function () {
    $this->post('/waitlist', ['email' => 'a@example.com'])
        ->assertRedirect()
        ->assertCookieMissing(config('session.cookie'))
        ->assertCookieMissing('XSRF-TOKEN');
});

it('shows the form, the result and the errors on the landing page', function () {
    $this->get('/')->assertOk()
        ->assertSee('action="'.route('waitlist.store').'"', false)
        ->assertSee('name="website"', false)
        ->assertSee('Join the waitlist')
        ->assertDontSee('Coming soon for');

    $this->get('/?waitlist=joined')->assertSee("You're on the list.", false)->assertDontSee('name="email"', false);
    $this->get('/?waitlist=invalid')->assertSee("That email doesn't look right.", false);
    $this->get('/?waitlist=busy')->assertSee('Too many tries');
});

it('exports the waitlist as CSV, optionally by platform', function () {
    WaitlistSignup::create(['email' => 'i@example.com', 'platform' => 'iphone', 'source' => 'hero', 'consented_at' => now()]);
    WaitlistSignup::create(['email' => 'a@example.com', 'platform' => 'android', 'source' => 'cta', 'consented_at' => now()]);
    WaitlistSignup::create(['email' => 'b@example.com', 'platform' => 'both', 'source' => 'cta', 'consented_at' => now()]);

    $path = tempnam(sys_get_temp_dir(), 'wl');
    $this->artisan('waitlist:export', ['path' => $path, '--platform' => 'android'])
        ->expectsOutput("Wrote 2 signups to {$path}")
        ->assertSuccessful();

    $rows = array_map(str_getcsv(...), file($path, FILE_IGNORE_NEW_LINES));
    unlink($path);
    expect($rows[0])->toBe(['email', 'platform', 'source', 'signed_up_at'])
        ->and(array_column(array_slice($rows, 1), 0))->toBe(['a@example.com', 'b@example.com']);
});

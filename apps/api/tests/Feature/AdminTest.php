<?php

use App\Models\Food;
use App\Models\User;
use App\Models\VoiceLog;
use App\Models\WaitlistSignup;
use App\Services\VoiceLog\FoodMatcher;
use Database\Seeders\FoodSeeder;
use Illuminate\Support\Facades\RateLimiter;

beforeEach(function () {
    config(['admin.emails' => ['boss@dne.test']]);
    $this->admin = User::factory()->create(['email' => 'boss@dne.test', 'name' => 'Boss']);
    $this->user = User::factory()->create(['email' => 'asha@example.com', 'name' => 'Asha']);
    RateLimiter::clear('login:boss@dne.test|127.0.0.1');
    RateLimiter::clear('login-ip:127.0.0.1');
});

function lunchWith(User $u, string $food, ?int $foodId = null): void
{
    $m = $u->mealEntries()->create(['meal_slot' => 'lunch', 'logged_at' => now(), 'kcal_total' => null, 'kcal_incomplete' => true]);
    $m->items()->create(['name' => $food, 'qty' => 1, 'unit' => null, 'kcal' => null, 'food_id' => $foodId]);
}

it('sends guests to the sign-in page', function (string $path) {
    $this->get($path)->assertRedirect('/admin/login');
})->with(['/admin', '/admin/users', '/admin/waitlist', '/admin/foods', '/admin/api', '/admin/api/openapi.yaml', '/admin/waitlist.csv']);

it('signs an admin in with their normal account', function () {
    $this->get('/admin/login')->assertOk()->assertSee('Admin sign in');

    $this->post('/admin/login', ['email' => ' Boss@DNE.test ', 'password' => 'password'])
        ->assertRedirect('/admin');
    $this->assertAuthenticatedAs($this->admin, 'web');

    $this->get('/admin')->assertOk()
        ->assertSee('Overview')
        ->assertHeader('Cache-Control', 'no-store, private')
        ->assertHeader('X-Frame-Options', 'DENY');
});

it('gives the same answer for wrong password, unknown email and non-admins', function (array $creds) {
    $this->from('/admin/login')->post('/admin/login', $creds)
        ->assertRedirect('/admin/login')
        ->assertSessionHasErrors(['email' => "Those details don't match an admin account."]);
    $this->assertGuest('web');
})->with([
    'wrong password' => [['email' => 'boss@dne.test', 'password' => 'nope']],
    'unknown email' => [['email' => 'who@dne.test', 'password' => 'password']],
    'not an admin' => [['email' => 'asha@example.com', 'password' => 'password']],
]);

it('throttles sign-in attempts', function () {
    foreach (range(1, 5) as $_) {
        $this->post('/admin/login', ['email' => 'boss@dne.test', 'password' => 'nope']);
    }
    $this->post('/admin/login', ['email' => 'boss@dne.test', 'password' => 'password'])->assertTooManyRequests();
});

it('ends the session when someone is taken off the admin list', function () {
    $this->actingAs($this->admin, 'web')->get('/admin')->assertOk();

    config(['admin.emails' => []]);
    $this->get('/admin')->assertRedirect('/admin/login');
    $this->assertGuest('web');
});

it('protects admin forms with CSRF', function () {
    // Laravel skips the CSRF check while running tests, so check the wiring instead.
    expect(app('router')->getRoutes()->getByName('admin.login.attempt')->gatherMiddleware())->toContain('web')
        ->and(app('router')->getRoutes()->getByName('admin.foods.store')->gatherMiddleware())->toContain('web');
    $this->get('/admin/login')->assertSee('name="_token"', false);
});

it('logs out', function () {
    $this->actingAs($this->admin, 'web')->post('/admin/logout')->assertRedirect('/admin/login');
    $this->assertGuest('web');
});

it('shows counts, never anyone\'s logs', function () {
    VoiceLog::create(['user_id' => $this->user->id, 'source' => 'text', 'transcript' => 'secret pizza confession', 'status' => 'confirmed']);
    VoiceLog::create(['user_id' => $this->user->id, 'source' => 'voice', 'transcript' => 'mumble', 'status' => 'failed']);
    lunchWith($this->user, 'private snack');
    WaitlistSignup::create(['email' => 'w@example.com', 'platform' => 'android', 'consented_at' => now()]);

    $this->actingAs($this->admin, 'web')->get('/admin')->assertOk()
        ->assertSee('confirmed 1')
        ->assertSee('failed 1')
        ->assertSee('50%')
        ->assertSee('android 1')
        ->assertDontSee('secret pizza')
        ->assertDontSee('private snack', 'a food one person logged stays hidden');

    $this->get('/admin/users')->assertOk()
        ->assertSee('asha@example.com')
        ->assertDontSee('secret pizza');
});

it('lists unmatched foods once several people logged them', function () {
    $other = User::factory()->create();
    lunchWith($this->user, 'thepla');
    lunchWith($other, 'thepla');
    lunchWith($this->user, 'thepla');

    $this->actingAs($this->admin, 'web')->get('/admin')->assertOk()
        ->assertSeeInOrder(['thepla', '3', '2', 'Add as new food']);
});

it('offers the closest food and adds an unmatched name as its alias in one click', function () {
    $this->seed(FoodSeeder::class);
    $other = User::factory()->create();
    lunchWith($this->user, 'biriyani');
    lunchWith($other, 'biriyani');

    $this->actingAs($this->admin, 'web')->get('/admin')->assertOk()
        ->assertSeeInOrder(['biriyani', 'Add as alias of biryani']);

    $biryani = Food::where('name', 'biryani')->first();
    $this->post("/admin/foods/{$biryani->id}/aliases", ['alias' => ' Biriyani '])
        ->assertRedirect('/admin')->assertSessionHas('status', '"biriyani" now matches biryani.');
    expect($biryani->fresh()->aliases)->toContain('biriyani');
    expect(app(FoodMatcher::class)->match('biriyani', 1, 'plate')['source'])->toBe('db');

    // A name already taken by any food is refused.
    $this->post("/admin/foods/{$biryani->id}/aliases", ['alias' => 'dal'])->assertSessionHasErrors('alias');
});

it('searches users', function () {
    $this->actingAs($this->admin, 'web')->get('/admin/users?q=asha')->assertOk()
        ->assertSee('asha@example.com')->assertDontSee('boss@dne.test</td>', false);
});

it('lists and exports the waitlist', function () {
    WaitlistSignup::create(['email' => 'a@example.com', 'platform' => 'iphone', 'source' => 'hero', 'consented_at' => now()]);
    WaitlistSignup::create(['email' => 'b@example.com', 'platform' => 'android', 'source' => 'cta', 'consented_at' => now()]);

    $this->actingAs($this->admin, 'web')->get('/admin/waitlist?platform=iphone')->assertOk()
        ->assertSee('a@example.com')->assertDontSee('b@example.com');

    $csv = $this->get('/admin/waitlist.csv')->assertOk()
        ->assertHeader('Content-Type', 'text/csv; charset=UTF-8')
        ->streamedContent();
    expect($csv)->toStartWith("email,platform,source,signed_up_at\n")
        ->toContain('a@example.com,iphone,hero,')
        ->toContain('b@example.com,android,cta,');
});

it('adds a food that the voice log then matches', function () {
    $this->actingAs($this->admin, 'web')->get('/admin/foods?add=thepla')->assertOk()->assertSee('value="thepla"', false);

    $this->post('/admin/foods', [
        'name' => ' Thepla ', 'aliases' => 'Methi Thepla, thepla', 'kcal_per_serving' => '120', 'serving_unit' => 'Piece', 'kcal_per_100' => '',
    ])->assertRedirect('/admin/foods?q=thepla')->assertSessionHas('status', 'Added thepla.');

    $food = Food::where('name', 'thepla')->sole();
    expect($food->aliases)->toBe(['methi thepla', 'thepla'])
        ->and($food->serving_unit)->toBe('piece')
        ->and($food->source)->toBe('manual')
        ->and(app(FoodMatcher::class)->match('methi thepla', 2, 'piece')['kcal'])->toBe(240.0);
});

it('validates foods', function (array $body, string $field) {
    Food::create(['name' => 'roti', 'kcal_per_serving' => 120, 'serving_unit' => 'piece', 'source' => 'manual']);

    $this->actingAs($this->admin, 'web')->from('/admin/foods')->post('/admin/foods', $body)
        ->assertRedirect('/admin/foods')->assertSessionHasErrors($field);
})->with([
    'duplicate name' => [['name' => 'Roti', 'kcal_per_100' => 300], 'name'],
    'no calories at all' => [['name' => 'dal'], 'kcal_per_serving'],
    'serving kcal without a unit' => [['name' => 'dal', 'kcal_per_serving' => 150], 'serving_unit'],
    'negative kcal' => [['name' => 'dal', 'kcal_per_100' => -5], 'kcal_per_100'],
]);

it('edits a food', function () {
    $food = Food::create(['name' => 'roti', 'kcal_per_serving' => 120, 'serving_unit' => 'piece', 'source' => 'manual']);

    $this->actingAs($this->admin, 'web')->get("/admin/foods/{$food->id}/edit")->assertOk()->assertSee('Edit roti');
    $this->put("/admin/foods/{$food->id}", ['name' => 'roti', 'kcal_per_serving' => 110, 'serving_unit' => 'piece'])
        ->assertRedirect('/admin/foods?q=roti');

    expect($food->fresh()->kcal_per_serving)->toBe(110.0);
});

it('serves the API console and the contract pointed at this server', function () {
    config(['app.url' => 'https://api.bolofit.test']);
    url()->forceRootUrl('https://api.bolofit.test');

    $this->actingAs($this->admin, 'web')->get('/admin/api')->assertOk()
        ->assertSee('/vendor/swagger-ui/swagger-ui-bundle.js', false)
        ->assertSee('data-spec="'.url('/admin/api/openapi.yaml').'"', false);

    $yaml = $this->get('/admin/api/openapi.yaml')->assertOk()
        ->assertHeader('Content-Type', 'application/yaml; charset=UTF-8')->getContent();
    expect($yaml)->toContain("servers:\n  - url: http://api.bolofit.test/api/v1\n")
        ->not->toContain('localhost:8000')
        ->toContain('/me/export:');
});

it('says so when the contract file is missing', function () {
    config(['admin.openapi_path' => '/nope/openapi.yaml']);
    $this->actingAs($this->admin, 'web')->get('/admin/api/openapi.yaml')->assertNotFound();
});

it('keeps the marketing pages cookie-free', function () {
    expect($this->get('/')->headers->getCookies())->toBe([]);
});

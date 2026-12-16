<?php

use App\Models\User;
use App\Models\VoiceLog;
use App\Services\Admin\AdminStats;
use App\Services\VoiceLog\FrequentMeals;
use Carbon\CarbonImmutable;
use Database\Seeders\FoodSeeder;
use Illuminate\Support\Facades\DB;

beforeEach(function () {
    $this->seed(FoodSeeder::class);
    $this->user = User::factory()->create(['timezone' => 'Asia/Kolkata']);
    $this->withToken($this->user->createToken('phone')->plainTextToken);
});

/** A saved meal $daysAgo days ago at $time (Kolkata). Items: [name, qty, unit]. */
function usualMeal(User $u, int $daysAgo, string $slot, array $items, string $time = '13:00'): void
{
    $at = CarbonImmutable::now('Asia/Kolkata')->subDays($daysAgo)->setTimeFromTimeString($time)->utc();
    $m = $u->mealEntries()->create(['meal_slot' => $slot, 'logged_at' => $at, 'kcal_total' => 300, 'kcal_incomplete' => false]);
    foreach ($items as [$name, $qty, $unit]) {
        $m->items()->create(['name' => $name, 'qty' => $qty, 'unit' => $unit, 'kcal' => 100]);
    }
}

it('lists meals eaten at least twice in 30 days, the current slot first, then the most often', function () {
    $lunch = [['roti', 2, 'piece'], ['dal', 1, 'bowl'], ['curd', 1, 'bowl']];
    foreach ([1, 2, 3] as $d) {
        usualMeal($this->user, $d, 'lunch', $lunch);
    }
    // Same foods in another order still count as the same meal.
    usualMeal($this->user, 4, 'breakfast', [['poha', 1, 'plate'], ['chai', 1, 'cup']], '08:30');
    usualMeal($this->user, 5, 'breakfast', [['chai', 1, 'cup'], ['poha', 1, 'plate']], '08:30');
    usualMeal($this->user, 6, 'dinner', [['biryani', 1, 'plate']], '20:00');          // once: not usual
    usualMeal($this->user, 40, 'dinner', [['biryani', 1, 'plate']], '20:00');         // too old
    usualMeal(User::factory()->create(), 1, 'dinner', [['biryani', 1, 'plate']]);   // someone else's

    $this->travelTo(CarbonImmutable::parse('today 08:00', 'Asia/Kolkata'));
    $chips = $this->getJson('/api/v1/meals/frequent?timezone=Asia/Calcutta')->assertOk()->json('data');

    expect(array_column($chips, 'meal_slot'))->toBe(['breakfast', 'lunch'])
        ->and($chips[0])->toMatchArray(['label' => 'poha, chai', 'times' => 2])
        ->and($chips[1])->toMatchArray(['label' => '2 roti, dal, curd', 'times' => 3])
        ->and($chips[1]['items'][0])->toEqual(['name' => 'roti', 'qty' => 2, 'unit' => 'piece'])
        ->and($chips[1]['key'])->toMatch('/^[0-9a-f]{12}$/');

    // At lunchtime, lunch comes first.
    $this->travelTo(CarbonImmutable::parse('today 13:00', 'Asia/Kolkata'));
    expect($this->getJson('/api/v1/meals/frequent')->json('data.0.meal_slot'))->toBe('lunch');
});

it('makes a draft without Groq, logged now, with calories from the food DB, and confirms it as usual', function () {
    usualMeal($this->user, 1, 'lunch', [['roti', 2, 'piece'], ['dal', 1, 'bowl'], ['thepla', 1, null]]);
    usualMeal($this->user, 2, 'lunch', [['roti', 2, 'piece'], ['dal', 1, 'bowl'], ['thepla', 1, null]]);
    $this->travelTo(CarbonImmutable::parse('today 13:05', 'Asia/Kolkata'));
    $key = $this->getJson('/api/v1/meals/frequent')->json('data.0.key');

    $res = $this->postJson("/api/v1/meals/frequent/{$key}/draft", ['timezone' => 'Asia/Kolkata'])->assertOk()
        ->assertJsonPath('data.status', 'draft')
        ->assertJsonPath('data.origin', 'repeat')
        ->assertJsonPath('data.transcript', '2 roti, dal, thepla');
    $entry = $res->json('data.draft.entries.0');
    expect($entry['logged_at'])->toBe(CarbonImmutable::now('Asia/Kolkata')->format('Y-m-d\TH:i'))
        ->and($entry['meal_slot'])->toBe('lunch')
        ->and($entry['kcal_total'])->toEqual(390) // 2 roti 240 + dal 150; thepla unknown, never guessed
        ->and($entry['kcal_incomplete'])->toBeTrue()
        ->and(array_column($entry['food_items'], 'kcal_source'))->toBe(['db', 'db', 'unmatched']);

    $this->postJson("/api/v1/voice-logs/{$res->json('data.id')}/confirm", ['draft' => $res->json('data.draft')])->assertCreated();
    expect($this->user->mealEntries()->count())->toBe(3)
        ->and(VoiceLog::where('origin', 'repeat')->value('status'))->toBe('confirmed');
});

it('only drafts the user\'s own usual meals', function () {
    $other = User::factory()->create(['timezone' => 'Asia/Kolkata']);
    usualMeal($other, 1, 'lunch', [['dal', 1, 'bowl']]);
    usualMeal($other, 2, 'lunch', [['dal', 1, 'bowl']]);
    $key = app(FrequentMeals::class)->forUser($other, 'Asia/Kolkata')[0]['key'];

    $this->postJson("/api/v1/meals/frequent/{$key}/draft")->assertNotFound();
    $this->postJson('/api/v1/meals/frequent/not-a-key/draft')->assertNotFound();
    expect(VoiceLog::count())->toBe(0);
});

it('validates the timezone and needs a login', function () {
    $this->getJson('/api/v1/meals/frequent?timezone=Mars/Base')->assertUnprocessable()->assertJsonValidationErrors('timezone');
    $this->getJson('/api/v1/meals/frequent')->assertOk()->assertJsonPath('data', []);
    $this->app['auth']->forgetGuards();
    $this->withToken('nope')->getJson('/api/v1/meals/frequent')->assertUnauthorized();
});

it('labels amounts and picks the slot for the time of day', function () {
    expect(FrequentMeals::label([
        ['name' => 'roti', 'qty' => 2.0, 'unit' => 'piece'],
        ['name' => 'rice', 'qty' => 1.5, 'unit' => 'bowl'],
        ['name' => 'dal', 'qty' => null, 'unit' => null],
    ]))->toBe('2 roti, 1.5 bowl rice, dal');

    $at = fn (string $t) => FrequentMeals::slotAt(CarbonImmutable::parse("2026-12-16 {$t}"));
    expect([$at('06:00'), $at('12:30'), $at('17:00'), $at('21:00'), $at('02:00')])
        ->toBe(['breakfast', 'lunch', 'snack', 'dinner', 'dinner']);
});

it('counts drafts from usual meals on the admin overview', function () {
    VoiceLog::create(['user_id' => $this->user->id, 'source' => 'text', 'origin' => 'repeat', 'transcript' => 'dal', 'status' => 'confirmed']);
    expect(app(AdminStats::class)->overview()['repeat_logs_7d'])->toBe(1);
    expect(DB::table('voice_logs')->whereNull('origin')->count())->toBe(0);
});

<?php

use App\Models\User;
use App\Support\SentryScrubber;
use Illuminate\Support\Facades\Route;
use Laravel\Sanctum\Sanctum;
use Sentry\Breadcrumb;
use Sentry\ClientBuilder;
use Sentry\HttpClient\HttpClientInterface;
use Sentry\HttpClient\Request as SentryRequest;
use Sentry\HttpClient\Response as SentryResponse;
use Sentry\Options;
use Sentry\SentrySdk;
use Sentry\State\HubInterface;

/** M36: what reaches Sentry from a health app. Sent through the real SDK to a fake transport. */
class RecordingSentryClient implements HttpClientInterface
{
    public array $bodies = [];

    public function sendRequest(SentryRequest $request, Options $options): SentryResponse
    {
        $this->bodies[] = (string) $request->getStringBody();

        return new SentryResponse(200, [], '');
    }
}

function sentryTo(RecordingSentryClient $client): void
{
    config(['sentry.dsn' => 'https://public@o1.ingest.sentry.io/1', 'sentry.http_client' => $client]);
    app()->forgetInstance(ClientBuilder::class);
    app()->forgetInstance(HubInterface::class);
    app(HubInterface::class); // rebuilt from config; makes itself the current hub
}

afterEach(fn () => SentrySdk::getCurrentHub()->bindClient(ClientBuilder::create([])->getClient()));

it('is off without a DSN', function () {
    expect(config('sentry.dsn'))->toBeNull();
});

it('sends the error type and stack, never what the user sent or who they are', function () {
    // Sensitive values are assembled, never written whole in this file: Sentry sends a few source
    // lines around each frame (that's code, and fine), so a literal here would look like a leak.
    [$lab, $email, $name, $token, $said] = ['LDL '.(180 + 10).' mg/dL', 'asha'.'@example.com', 'Asha'.' Rao', 'secret-'.'token-123', 'my sugar '.'was 240'];
    [$path, $query] = ['__boom/'.'ldl', 'note='.'private'];
    $client = new RecordingSentryClient;
    sentryTo($client);
    Route::middleware(['api', 'auth:sanctum'])->post('/api/v1/__boom/{marker}', function () {
        // Built from user data at runtime, like a real error (the literal must not sit in the source,
        // because Sentry sends the source lines around a frame, which are our code).
        throw new RuntimeException(request('lab').' for '.request()->user()->email);
    });
    Sanctum::actingAs(User::factory()->create(['email' => $email, 'name' => $name]));

    $this->withHeaders(['Authorization' => 'Bearer '.$token])
        ->postJson("/api/v1/{$path}?{$query}", ['text' => 'two roti and '.$said, 'lab' => $lab])
        ->assertStatus(500);
    SentrySdk::getCurrentHub()->getClient()?->flush();

    expect($client->bodies)->not->toBeEmpty();
    $sent = implode("\n", $client->bodies);
    foreach ([$lab, $email, $name, $token, $said, $query, $path, '"ip_address"'] as $leak) {
        expect($sent)->not->toContain($leak);
    }
    $event = collect(explode("\n", $client->bodies[0]))->map(fn ($l) => json_decode($l, true))->firstWhere('platform', 'php');
    expect($event['exception']['values'][0])->toMatchArray(['type' => RuntimeException::class, 'value' => SentryScrubber::REDACTED])
        ->and($event['exception']['values'][0]['stacktrace']['frames'])->not->toBeEmpty()
        ->and($event['transaction'])->toBe('/api/v1/__boom/{marker}') // the pattern, never the real URL
        ->and($event)->not->toHaveKeys(['request', 'user', 'extra', 'breadcrumbs']);
});

it('drops breadcrumbs and keeps every collection switch off', function () {
    expect(SentryScrubber::dropBreadcrumb(new Breadcrumb('info', 'default', 'log', 'sugar 240')))->toBeNull()
        ->and(config('sentry.send_default_pii'))->toBeFalse()
        ->and(config('sentry.traces_sample_rate'))->toBeNull()
        ->and(config('sentry.enable_logs'))->toBeFalse()
        ->and(array_filter(config('sentry.breadcrumbs')))->toBe([])
        ->and(config('sentry.data_collection'))->toMatchArray([
            'user_info' => false, 'http_bodies' => [], 'database_query_data' => false, 'stack_frame_variables' => false,
            'gen_ai' => ['inputs' => false, 'outputs' => false],
        ]);
});

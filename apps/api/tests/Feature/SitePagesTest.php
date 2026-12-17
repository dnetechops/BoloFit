<?php

it('serves the landing page', function () {
    $this->get('/')
        ->assertOk()
        ->assertSee('Just say it.')
        ->assertSee('id="features"', false)
        ->assertSee('id="how"', false)
        ->assertSee('id="download"', false)
        ->assertSee('/site.webmanifest', false)
        ->assertDontSee('Laravel');
});

it('sends the old intro page to the how-it-works section', function () {
    $this->get('/intro')->assertStatus(301)->assertRedirect('/#how');
});

it('serves the brand icons and web manifest', function (string $path) {
    expect(file_exists(public_path($path)))->toBeTrue();
})->with(['favicon.ico', 'favicon.svg', 'site.webmanifest', 'images/apple-touch-icon.png', 'images/icon-192.png', 'images/icon-512.png', 'images/og-image.png', 'fonts/jakarta-latin.woff2']);

it('sets no session cookie on the static pages', function () {
    $this->get('/')->assertCookieMissing(config('session.cookie'));
});

it('serves the privacy policy with DNE, Groq and both laws', function () {
    $this->get('/privacy')
        ->assertOk()
        ->assertSee('Privacy Policy')
        ->assertSee('DNE')
        ->assertSee('Groq, Inc.')
        ->assertSee('OpenAI, L.L.C. (USA), backup only') // M34
        ->assertSee('Functional Software, Inc. (Sentry, USA)') // M36
        ->assertSee('Never the error', false)
        ->assertSee('Digital Personal Data Protection Act')
        ->assertSee('PIPEDA')
        ->assertSee('Limited Use')
        // M29: offline logs wait privately on the phone; sign-out deletes them.
        ->assertSee("waits in the app's private storage", false)
        ->assertSee('Signing out deletes anything still waiting');
});

it('serves the terms of use', function () {
    $this->get('/terms')
        ->assertOk()
        ->assertSee('Terms of Use')
        ->assertSee('Not medical advice');
});

it('marks unset legal details as to confirm, and shows them once set', function () {
    config(['legal.email' => null, 'legal.draft' => true]);
    $this->get('/privacy')->assertSee('[to confirm: privacy contact email]')->assertSee('pending legal review');

    config(['legal.email' => 'privacy@bolofit.test', 'legal.draft' => false]);
    $this->get('/privacy')
        ->assertSee('privacy@bolofit.test')
        ->assertDontSee('[to confirm: privacy contact email]')
        ->assertDontSee('pending legal review');
});

it('links privacy and terms from every page footer', function (string $path) {
    $this->get($path)->assertSee(route('privacy'), false)->assertSee(route('terms'), false);
})->with(['/', '/privacy', '/terms']);

it('covers lab results, vitals, consent and all three countries in the privacy policy', function () {
    $this->get('/privacy')->assertOk()
        ->assertSee('Lab results, vitals and weight history')
        ->assertSee('Turn off vitals')
        ->assertSee('no ranges, no flags, no advice')
        ->assertSee('Separate consent')
        ->assertSee('Law 25')
        ->assertSee('My Health My Data Act')
        ->assertSee('Health Breach Notification Rule')
        ->assertSee(route('consumer-health'), false)
        ->assertSee('[to confirm: privacy officer name]');
});

it('serves the US consumer health data policy, linked from every footer', function (string $path) {
    $this->get($path)->assertOk()->assertSee(route('consumer-health'), false);
})->with(['/', '/privacy', '/terms', '/consumer-health-privacy']);

it('says in the terms that lab results are not interpreted', function () {
    $this->get('/terms')->assertSee('it does not interpret them');
    $this->get('/consumer-health-privacy')
        ->assertSee('Consumer Health Data Privacy Policy')
        ->assertSee('not lab results')
        ->assertSee('Appeal');
});

it('says scanned reports are read on the phone and the photo or PDF is never uploaded', function () {
    $this->get('/privacy')->assertOk()
        ->assertSee('scan your report')
        ->assertSee('The photo or PDF is never uploaded to us or anyone else');
});

it('says the privacy policy covers background health sync and how to stop it', function () {
    $this->get('/privacy')->assertOk()
        ->assertSee('also syncs in the background')
        ->assertSee('Signing out stops it.');
});

it('says calories users add for foods stay private to them', function () {
    $this->get('/privacy')->assertOk()
        ->assertSee('You can add their calories yourself')
        ->assertSee('used only for your own logs, and no one else sees it', false);
});

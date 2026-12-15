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
        ->assertSee('Digital Personal Data Protection Act')
        ->assertSee('PIPEDA')
        ->assertSee('Limited Use');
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

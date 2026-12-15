<?php

it('serves the landing page', function () {
    $this->get('/')
        ->assertOk()
        ->assertSee('Log your whole day in one sentence.')
        ->assertSee(route('intro'), false)
        ->assertDontSee('Laravel');
});

it('serves the intro page', function () {
    $this->get('/intro')
        ->assertOk()
        ->assertSee('How '.config('app.name').' works', false)
        ->assertSee('Confirm once');
});

it('sets no session cookie on the static pages', function () {
    $this->get('/')->assertCookieMissing(config('session.cookie'));
});

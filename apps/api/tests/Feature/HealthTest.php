<?php

it('reports status, app name and version without auth', function () {
    config(['app.name' => 'BoloFit', 'app.version' => '0.1.0']);

    $this->getJson('/api/v1/health')
        ->assertOk()
        ->assertExactJson(['status' => 'ok', 'app' => 'BoloFit', 'version' => '0.1.0']);
});

it('keeps the voice-log routes behind sanctum', function () {
    $this->postJson('/api/v1/voice-logs', ['text' => 'chai', 'timezone' => 'Asia/Kolkata'])
        ->assertUnauthorized();
});

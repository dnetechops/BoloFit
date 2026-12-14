<?php

use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

/*
 * Feature tests boot Laravel and run against SQLite :memory: (phpunit.xml).
 * Stray HTTP is blocked: tests must never reach Groq. Use Http::fake().
 */
pest()->extend(TestCase::class)
    ->use(RefreshDatabase::class)
    ->beforeEach(fn () => Http::preventStrayRequests())
    ->in('Feature');

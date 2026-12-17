<?php

namespace App\Console\Commands;

use App\Models\User;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\Hash;

/**
 * Test accounts for the load test (M33; docs/runbooks/load-test.md). Each gets an API token, written
 * to a JSON file k6 reads. Accounts use the reserved .invalid domain so they can't be real people.
 * Refuses to run in production. --delete removes these accounts (and everything they logged).
 */
class LoadTestUsers extends Command
{
    public const DOMAIN = 'loadtest.invalid';

    protected $signature = 'loadtest:users {count=50 : Accounts to create} {--out= : Token file (default storage/app/loadtest-users.json)} {--delete : Remove all load-test accounts instead}';

    protected $description = 'Create (or --delete) load-test accounts with API tokens. Never in production.';

    public function handle(): int
    {
        if (app()->isProduction()) {
            $this->error('Refusing to run in production.');

            return self::FAILURE;
        }

        $mine = User::query()->where('email', 'like', '%@'.self::DOMAIN);
        if ($this->option('delete')) {
            $n = 0;
            (clone $mine)->each(function (User $u) use (&$n) {
                $u->tokens()->delete();
                $u->delete();
                $n++;
            });
            $this->info("Deleted {$n} load-test accounts.");

            return self::SUCCESS;
        }

        $count = max(1, (int) $this->argument('count'));
        $password = Hash::make(bin2hex(random_bytes(16))); // nobody signs in with it
        $tokens = [];
        for ($i = 1; $i <= $count; $i++) {
            $user = User::query()->firstOrCreate(
                ['email' => "user{$i}@".self::DOMAIN],
                ['name' => "Load test {$i}", 'password' => $password, 'timezone' => 'Asia/Kolkata'],
            );
            $tokens[] = $user->createToken('loadtest')->plainTextToken;
        }

        $out = $this->option('out') ?? storage_path('app/loadtest-users.json');
        file_put_contents($out, json_encode(['tokens' => $tokens], JSON_PRETTY_PRINT)."\n");
        $this->info("{$count} accounts ready; tokens in {$out}");

        return self::SUCCESS;
    }
}

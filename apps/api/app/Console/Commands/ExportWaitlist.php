<?php

namespace App\Console\Commands;

use App\Services\Waitlist\WaitlistService;
use Illuminate\Console\Command;

class ExportWaitlist extends Command
{
    protected $signature = 'waitlist:export {path? : CSV file to write (default: stdout)} {--platform= : iphone, android or both}';

    protected $description = 'Export waitlist signups as CSV (email, platform, source, signed_up_at)';

    public function handle(): int
    {
        $path = $this->argument('path');
        $out = fopen($path ?? 'php://stdout', 'w');

        $count = app(WaitlistService::class)->writeCsv($out, $this->option('platform'));

        if ($path) {
            fclose($out);
            $this->info("Wrote {$count} signups to {$path}");
        }

        return self::SUCCESS;
    }
}

<?php

namespace App\Console\Commands;

use App\Models\WaitlistSignup;
use Illuminate\Console\Command;

class ExportWaitlist extends Command
{
    protected $signature = 'waitlist:export {path? : CSV file to write (default: stdout)} {--platform= : iphone, android or both}';

    protected $description = 'Export waitlist signups as CSV (email, platform, source, signed_up_at)';

    public function handle(): int
    {
        $path = $this->argument('path');
        $out = fopen($path ?? 'php://stdout', 'w');
        fputcsv($out, ['email', 'platform', 'source', 'signed_up_at'], escape: '');

        $count = 0;
        WaitlistSignup::query()
            ->when($this->option('platform'), fn ($q, $p) => $q->whereIn('platform', [$p, 'both']))
            ->orderBy('id')
            ->each(function (WaitlistSignup $s) use ($out, &$count) {
                fputcsv($out, [$s->email, $s->platform, $s->source, $s->created_at?->toIso8601String()], escape: '');
                $count++;
            });

        if ($path) {
            fclose($out);
            $this->info("Wrote {$count} signups to {$path}");
        }

        return self::SUCCESS;
    }
}

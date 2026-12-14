<?php

namespace App\Console\Commands;

use App\Models\Exercise;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\Storage;

/**
 * Imports yuhonas/free-exercise-db (public domain / Unlicense) into `exercises`
 * and copies images to OUR storage (S3/CDN in prod). Never hotlink GitHub.
 *
 *   git clone --depth 1 https://github.com/yuhonas/free-exercise-db data/vendor/free-exercise-db
 *   php artisan exercises:import
 */
class ImportExercises extends Command
{
    protected $signature = 'exercises:import {path? : Path to free-exercise-db clone} {--disk=public}';

    protected $description = 'Import the free-exercise-db dataset with images';

    public function handle(): int
    {
        $root = rtrim($this->argument('path') ?? base_path('../../data/vendor/free-exercise-db'), '/');
        $json = "{$root}/dist/exercises.json";

        if (! is_file($json)) {
            $this->error("Not found: {$json}. Clone the repo first (see command docblock).");

            return self::FAILURE;
        }

        $items = json_decode(file_get_contents($json), true, flags: JSON_THROW_ON_ERROR);
        $disk = Storage::disk($this->option('disk'));
        $bar = $this->output->createProgressBar(count($items));

        foreach ($items as $x) {
            $images = [];
            foreach ($x['images'] ?? [] as $rel) {
                $src = "{$root}/exercises/{$rel}";
                $dest = "exercises/{$rel}";
                if (is_file($src) && ! $disk->exists($dest)) {
                    $disk->put($dest, file_get_contents($src));
                }
                $images[] = $dest;
            }

            Exercise::updateOrCreate(['slug' => $x['id']], [
                'name' => $x['name'],
                'category' => $x['category'] ?? null,
                'level' => $x['level'] ?? null,
                'equipment' => $x['equipment'] ?? null,
                'primary_muscles' => $x['primaryMuscles'] ?? [],
                'secondary_muscles' => $x['secondaryMuscles'] ?? [],
                'instructions' => $x['instructions'] ?? [],
                'images' => $images,
            ]);
            $bar->advance();
        }

        $bar->finish();
        $this->newLine();
        $this->info('Imported '.count($items).' exercises.');

        return self::SUCCESS;
    }
}

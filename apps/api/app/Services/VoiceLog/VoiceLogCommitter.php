<?php

namespace App\Services\VoiceLog;

use App\Models\User;
use App\Models\VoiceLog;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\DB;

/** Writes a user-confirmed draft into the real tables, atomically. */
class VoiceLogCommitter
{
    public function commit(User $user, VoiceLog $log, array $draft): array
    {
        return DB::transaction(function () use ($user, $log, $draft) {
            $out = ['meals' => [], 'exercises' => [], 'water' => [], 'sleep' => [], 'schedules' => []];

            foreach ($draft['entries'] as $e) {
                $at = isset($e['logged_at']) ? CarbonImmutable::parse($e['logged_at']) : now();

                switch ($e['type']) {
                    case 'meal':
                        $meal = $user->mealEntries()->create([
                            'voice_log_id' => $log->id,
                            'meal_slot' => $e['meal_slot'] ?? 'snack',
                            'logged_at' => $at,
                            'kcal_total' => $e['kcal_total'] ?? null,
                            'kcal_incomplete' => $e['kcal_incomplete'] ?? true,
                        ]);
                        foreach ($e['food_items'] ?? [] as $i) {
                            $meal->items()->create([
                                'food_id' => $i['food_id'] ?? null,
                                'name' => $i['name'],
                                'qty' => $i['qty'] ?? null,
                                'unit' => $i['unit'] ?? null,
                                'kcal' => $i['kcal'] ?? null,
                            ]);
                        }
                        $out['meals'][] = $meal->id;
                        break;

                    case 'exercise':
                        $out['exercises'][] = $user->exerciseEntries()->create([
                            'voice_log_id' => $log->id,
                            'name' => $e['exercise_name'],
                            'logged_at' => $at,
                            'duration_min' => $e['duration_min'] ?? null,
                            'distance_km' => $e['distance_km'] ?? null,
                            'sets' => $e['sets'] ?? null,
                            'reps' => $e['reps'] ?? null,
                            'weight_kg' => $e['weight_kg'] ?? null,
                        ])->id;
                        break;

                    case 'water':
                        $out['water'][] = $user->waterEntries()->create([
                            'voice_log_id' => $log->id, 'ml' => $e['water_ml'], 'logged_at' => $at,
                        ])->id;
                        break;

                    case 'sleep':
                        $out['sleep'][] = $user->sleepEntries()->create([
                            'voice_log_id' => $log->id, 'hours' => $e['sleep_hours'], 'logged_at' => $at,
                        ])->id;
                        break;
                }
            }

            foreach ($draft['schedule_changes'] as $c) {
                $existing = $user->schedules()->where('type', $c['type'])->where('label', $c['label'])->first()
                    ?? $user->schedules()->where('type', $c['type'])->first();

                if ($c['action'] === 'remove') {
                    $existing?->update(['active' => false]);
                } elseif ($c['action'] === 'update' && $existing) {
                    $existing->update(array_filter([
                        'time' => $c['time'] ?? null,
                        'days' => $c['days'] ?: null,
                    ]) + ['active' => true]);
                } else {
                    $existing = $user->schedules()->create([
                        'type' => $c['type'], 'label' => $c['label'],
                        'time' => $c['time'], 'days' => $c['days'], 'active' => true,
                    ]);
                }
                if ($existing) {
                    $out['schedules'][] = $existing->id;
                }
            }

            $log->update(['status' => 'confirmed', 'confirmed' => $draft]);

            return $out;
        });
    }
}

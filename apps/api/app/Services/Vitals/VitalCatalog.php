<?php

namespace App\Services\Vitals;

/**
 * The vitals we read, their storage unit and the plausible limits a reading must fall in
 * (to reject unit mix-ups, not to judge health). NEVER normal ranges or advice: BoloFit is
 * not a medical device.
 */
final class VitalCatalog
{
    /** @var array<string, array{name:string, unit:string, min:float, max:float, min2?:float, max2?:float}> */
    public const KINDS = [
        'spo2' => ['name' => 'Blood oxygen', 'unit' => '%', 'min' => 50, 'max' => 100],
        'resp_rate' => ['name' => 'Respiratory rate', 'unit' => 'breaths/min', 'min' => 4, 'max' => 60],
        'body_temp' => ['name' => 'Body temperature', 'unit' => '°C', 'min' => 30, 'max' => 45],
        'bp' => ['name' => 'Blood pressure', 'unit' => 'mmHg', 'min' => 50, 'max' => 260, 'min2' => 30, 'max2' => 200],
        'glucose' => ['name' => 'Blood glucose', 'unit' => 'mg/dL', 'min' => 20, 'max' => 600],
    ];

    /** @return list<string> */
    public static function keys(): array
    {
        return array_keys(self::KINDS);
    }

    public static function unit(string $kind): string
    {
        return self::KINDS[$kind]['unit'];
    }
}

<?php

namespace App\Services\HealthProfile;

/**
 * The lab tests a user can record. Each has a standard unit (used for charts) and the other
 * units labs print in India, the US and Canada (Canada mostly uses SI units), with the factor
 * that converts a value in that unit to the standard unit.
 *
 * We deliberately ship NO normal ranges: they differ by lab, age and sex, and judging a value
 * would make the app a medical device. The app compares a value only with the range the user's
 * own lab printed on the report.
 */
final class BiomarkerCatalog
{
    /** @var array<string, array{name: string, group: string, units: array<string, float>}> First unit = standard. */
    public const MARKERS = [
        'vitamin_d' => ['name' => 'Vitamin D (25-OH)', 'group' => 'vitamins', 'units' => ['ng/mL' => 1.0, 'nmol/L' => 0.4006]],
        'vitamin_b12' => ['name' => 'Vitamin B12', 'group' => 'vitamins', 'units' => ['pg/mL' => 1.0, 'pmol/L' => 1.355]],
        'folate' => ['name' => 'Folate (B9)', 'group' => 'vitamins', 'units' => ['ng/mL' => 1.0, 'nmol/L' => 0.4413]],
        'hemoglobin' => ['name' => 'Haemoglobin', 'group' => 'blood', 'units' => ['g/dL' => 1.0, 'g/L' => 0.1]],
        'ferritin' => ['name' => 'Ferritin', 'group' => 'iron', 'units' => ['ng/mL' => 1.0, 'µg/L' => 1.0]],
        'iron' => ['name' => 'Serum iron', 'group' => 'iron', 'units' => ['µg/dL' => 1.0, 'µmol/L' => 5.585]],
        'calcium' => ['name' => 'Calcium', 'group' => 'minerals', 'units' => ['mg/dL' => 1.0, 'mmol/L' => 4.008]],
        'fasting_glucose' => ['name' => 'Fasting glucose', 'group' => 'sugar', 'units' => ['mg/dL' => 1.0, 'mmol/L' => 18.016]],
        'hba1c' => ['name' => 'HbA1c', 'group' => 'sugar', 'units' => ['%' => 1.0]],
        'total_cholesterol' => ['name' => 'Total cholesterol', 'group' => 'lipids', 'units' => ['mg/dL' => 1.0, 'mmol/L' => 38.67]],
        'ldl' => ['name' => 'LDL cholesterol', 'group' => 'lipids', 'units' => ['mg/dL' => 1.0, 'mmol/L' => 38.67]],
        'hdl' => ['name' => 'HDL cholesterol', 'group' => 'lipids', 'units' => ['mg/dL' => 1.0, 'mmol/L' => 38.67]],
        'triglycerides' => ['name' => 'Triglycerides', 'group' => 'lipids', 'units' => ['mg/dL' => 1.0, 'mmol/L' => 88.57]],
        'tsh' => ['name' => 'TSH (thyroid)', 'group' => 'thyroid', 'units' => ['mIU/L' => 1.0, 'µIU/mL' => 1.0]],
        'uric_acid' => ['name' => 'Uric acid', 'group' => 'other', 'units' => ['mg/dL' => 1.0, 'µmol/L' => 0.01681]],
    ];

    /** @return list<string> */
    public static function keys(): array
    {
        return array_keys(self::MARKERS);
    }

    public static function exists(string $key): bool
    {
        return isset(self::MARKERS[$key]);
    }

    /** @return list<string> */
    public static function units(string $key): array
    {
        return array_keys(self::MARKERS[$key]['units'] ?? []);
    }

    public static function standardUnit(string $key): string
    {
        return self::units($key)[0];
    }

    /** A value in $unit, converted to the marker's standard unit. */
    public static function toStandard(string $key, float $value, string $unit): float
    {
        return round($value * self::MARKERS[$key]['units'][$unit], 4);
    }

    /** @return list<array{key: string, name: string, group: string, standard_unit: string, units: list<string>}> */
    public static function all(): array
    {
        return array_map(fn (string $k) => [
            'key' => $k,
            'name' => self::MARKERS[$k]['name'],
            'group' => self::MARKERS[$k]['group'],
            'standard_unit' => self::standardUnit($k),
            'units' => self::units($k),
        ], self::keys());
    }
}

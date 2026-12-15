<?php

namespace App\Rules;

use Closure;
use DateTimeZone;
use Illuminate\Contracts\Validation\ValidationRule;

/**
 * A canonical IANA zone ("Asia/Kolkata", "UTC"). Run TimezoneNormalizer first so
 * legacy aliases are mapped. Abbreviations ("EST") and offsets ("+05:30") are rejected.
 */
class IanaTimezone implements ValidationRule
{
    public function validate(string $attribute, mixed $value, Closure $fail): void
    {
        if (! is_string($value) || ! in_array($value, DateTimeZone::listIdentifiers(), true)) {
            $fail('The :attribute must be a valid timezone, e.g. Asia/Kolkata.');
        }
    }
}

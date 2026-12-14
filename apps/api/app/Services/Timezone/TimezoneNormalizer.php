<?php

namespace App\Services\Timezone;

/**
 * Maps legacy IANA aliases that phones still report to their canonical zone, so we
 * store one spelling and don't depend on the server's tzdata shipping backward links.
 * Add entries here when a device reports one we reject.
 */
class TimezoneNormalizer
{
    /** @var array<string, string> */
    public const ALIASES = [
        'Asia/Calcutta' => 'Asia/Kolkata',
        'Asia/Katmandu' => 'Asia/Kathmandu',
        'Asia/Dacca' => 'Asia/Dhaka',
        'Asia/Rangoon' => 'Asia/Yangon',
        'Asia/Saigon' => 'Asia/Ho_Chi_Minh',
        'Asia/Thimbu' => 'Asia/Thimphu',
        'Asia/Ulan_Bator' => 'Asia/Ulaanbaatar',
        'Asia/Istanbul' => 'Europe/Istanbul',
        'Europe/Kiev' => 'Europe/Kyiv',
        'Atlantic/Faeroe' => 'Atlantic/Faroe',
        'America/Buenos_Aires' => 'America/Argentina/Buenos_Aires',
        'America/Indianapolis' => 'America/Indiana/Indianapolis',
        'America/Montreal' => 'America/Toronto',
        'Australia/ACT' => 'Australia/Sydney',
        'Australia/NSW' => 'Australia/Sydney',
        'US/Eastern' => 'America/New_York',
        'US/Central' => 'America/Chicago',
        'US/Mountain' => 'America/Denver',
        'US/Pacific' => 'America/Los_Angeles',
        'US/Alaska' => 'America/Anchorage',
        'US/Hawaii' => 'Pacific/Honolulu',
        'Canada/Eastern' => 'America/Toronto',
        'Canada/Central' => 'America/Winnipeg',
        'Canada/Mountain' => 'America/Edmonton',
        'Canada/Pacific' => 'America/Vancouver',
        'Etc/UTC' => 'UTC',
        'Etc/UCT' => 'UTC',
        'Etc/Universal' => 'UTC',
        'Etc/Zulu' => 'UTC',
        'Universal' => 'UTC',
        'Zulu' => 'UTC',
        'GMT' => 'UTC',
        'Etc/GMT' => 'UTC',
        'Etc/Greenwich' => 'UTC',
    ];

    public function normalize(mixed $zone): mixed
    {
        return is_string($zone) ? (self::ALIASES[trim($zone)] ?? trim($zone)) : $zone;
    }
}

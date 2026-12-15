<?php

// Values shown on /privacy and /terms. Unset ones render as a visible "[to confirm]" placeholder.
return [
    'company' => env('LEGAL_COMPANY', 'DNE'),
    'entity' => env('LEGAL_ENTITY'),               // registered legal name
    'address' => env('LEGAL_ADDRESS'),
    'email' => env('LEGAL_EMAIL'),                 // privacy + support contact
    'grievance_officer' => env('LEGAL_GRIEVANCE_OFFICER'), // DPDP (India)
    'privacy_officer' => env('LEGAL_PRIVACY_OFFICER'),     // PIPEDA / Quebec Law 25 (Canada)
    'governing_law' => env('LEGAL_GOVERNING_LAW'), // e.g. "the laws of India"
    'hosting' => env('LEGAL_HOSTING_PROVIDER'),
    'effective_date' => env('LEGAL_EFFECTIVE_DATE', '2026-12-15'),
    // Shows a "draft, pending legal review" banner. Set false once a lawyer has signed off.
    'draft' => (bool) env('LEGAL_DRAFT', true),
];

{{-- Line icons (24px grid, 1.8 stroke, currentColor). Brand set generated from design/brand/icons/*.svg.
     Usage: @include('site.partials.icon', ['name' => 'water', 'size' => 24]) --}}
@php
    $paths = [
        'achievement' => '<path d="m12 3 2.7 5.5 6.1.9-4.4 4.3 1 6.1-5.4-2.9-5.4 2.9 1-6.1-4.4-4.3 6.1-.9L12 3Z"/>',
        'activity' => '<circle cx="12" cy="4" r="2"/><path d="m10 8-3 5 4 2-2 6m4-13 3 5 4 1m-9-1 4 2 2 6"/>',
        'blood-pressure' => '<path d="M3.5 17a8.5 8.5 0 1 1 17 0"/><path d="m12 17 4.5-5"/><circle cx="12" cy="17" r="1.2"/><path d="M6.5 13.5l1 .6M12 8.5v1.2M17.5 13.5l-1 .6"/>',
        'calories' => '<path d="M13 2c2 5-2 6-1 10 2-1 3-3 3-5 4 4 6 8 3 13a7 7 0 0 1-13-3c0-4 3-8 8-15Z"/>',
        'challenge' => '<path d="M8 4h8v4a4 4 0 0 1-8 0V4Zm0 2H4v2a4 4 0 0 0 4 4m8-6h4v2a4 4 0 0 1-4 4m-4 0v5m-4 4h8m-6-4h4"/>',
        'community' => '<circle cx="9" cy="8" r="3"/><circle cx="17" cy="9" r="2.5"/><path d="M3 20a6 6 0 0 1 12 0m1-5a5 5 0 0 1 5 5"/>',
        'goal' => '<circle cx="12" cy="12" r="9"/><circle cx="12" cy="12" r="5"/><circle cx="12" cy="12" r="1"/>',
        'health-insights' => '<path d="M4 20V12h4v8m4 0V7h4v13m4 0V3h4v17"/>',
        'heart-rate' => '<path d="M20 8c0 5-8 11-8 11S4 13 4 8a4 4 0 0 1 8-1 4 4 0 0 1 8 1Z"/><path d="M5 11h4l2-3 2 6 2-3h4"/>',
        'home' => '<path d="M4 10.5 12 4l8 6.5V19a1.5 1.5 0 0 1-1.5 1.5H15v-6H9v6H5.5A1.5 1.5 0 0 1 4 19v-8.5Z"/>',
        'notification' => '<path d="M18 9a6 6 0 0 0-12 0c0 7-3 7-3 9h18c0-2-3-2-3-9m-8 12h4"/>',
        'nutrition' => '<path d="M5 3v5a2.5 2.5 0 0 0 5 0V3M7.5 3v18"/><path d="M18 21V3c-2.2 1.6-3.5 4.6-3.5 8.5H18"/>',
        'profile' => '<circle cx="12" cy="8" r="4"/><path d="M4 21a8 8 0 0 1 16 0"/>',
        'protein' => '<path d="M4 14c0-5 4-9 9-9h7v7c0 5-4 9-9 9H4v-7Z"/><path d="M4 20 19 5"/>',
        'report-scan' => '<path d="M7 3h8l4 4v14H7zM15 3v5h4M10 12h6m-6 4h6M3 7V4h3m12 0h3v3M3 17v3h3m12 0h3v-3"/>',
        'settings' => '<circle cx="12" cy="12" r="3"/><path d="m19 13 2 1-2 4-2-1-2 1v2H9v-2l-2-1-2 1-2-4 2-1v-2l-2-1 2-4 2 1 2-1V4h6v2l2 1 2-1 2 4-2 1v2Z"/>',
        'sleep' => '<path d="M19 15A8 8 0 0 1 9 5a8 8 0 1 0 10 10Z"/><path d="m16 4 1 2 2 1-2 1-1 2-1-2-2-1 2-1 1-2Z"/>',
        'spo2' => '<path d="M12 3s-6 7-6 11a6 6 0 0 0 12 0c0-4-6-11-6-11Z"/><path d="M9 15h6"/>',
        'vitamins' => '<path d="M4.8 19.2a4 4 0 0 1 0-5.6l8.8-8.8a4 4 0 0 1 5.6 5.6l-8.8 8.8a4 4 0 0 1-5.6 0Z"/><path d="m9.2 9.2 5.6 5.6"/>',
        'voice-food-log' => '<path d="M12 3a3 3 0 0 0-3 3v6a3 3 0 0 0 6 0V6a3 3 0 0 0-3-3Z"/><path d="M5 11v1a7 7 0 0 0 14 0v-1M12 19v3m-4 0h8"/>',
        'water' => '<path d="M12 3s-6 7-6 11a6 6 0 0 0 12 0c0-4-6-11-6-11Z"/>',
        'weight' => '<path d="M4 7h16l2 14H2L4 7Z"/><path d="M12 11l2-2m-2 2-2-2"/><circle cx="12" cy="11" r="1"/>',
        'shield' => '<path d="M12 3l7 3v5c0 4.5-3 8.3-7 10-4-1.7-7-5.5-7-10V6l7-3z"/><path d="M9 12l2 2 4-4"/>',
        'lock' => '<rect x="5" y="11" width="14" height="10" rx="2"/><path d="M8 11V8a4 4 0 0 1 8 0v3"/>',
        'mail' => '<rect x="3" y="5" width="18" height="14" rx="2"/><path d="M3 7l9 6 9-6"/>',
        'check' => '<path d="M5 12l5 5 9-10"/>',
        'arrow' => '<path d="M5 12h14M13 6l6 6-6 6"/>',
        'menu' => '<path d="M4 7h16M4 12h16M4 17h16"/>',
    ];
    $aliases = ['mic' => 'voice-food-log', 'heart' => 'heart-rate', 'doc' => 'report-scan'];
    $d = $paths[$aliases[$name] ?? $name];
@endphp
<svg class="ico" width="{{ $size ?? 24 }}" height="{{ $size ?? 24 }}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">{!! $d !!}</svg>

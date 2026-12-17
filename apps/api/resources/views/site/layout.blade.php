<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
    <title>@yield('title', config('app.name'))</title>
    <meta name="description" content="@yield('description', 'Log meals, workouts, water and sleep in one sentence. English, Hindi or Hinglish.')">
    <link rel="icon" href="/favicon.ico" sizes="48x48">
    <link rel="icon" href="/favicon.svg" type="image/svg+xml">
    <link rel="apple-touch-icon" href="/images/apple-touch-icon.png">
    <link rel="manifest" href="/site.webmanifest">
    <meta name="theme-color" content="#153746">
    <meta property="og:type" content="website">
    <meta property="og:site_name" content="{{ config('app.name') }}">
    <meta property="og:title" content="@yield('title', config('app.name'))">
    <meta property="og:description" content="@yield('description', 'Log meals, workouts, water and sleep in one sentence. English, Hindi or Hinglish.')">
    <meta property="og:image" content="{{ url('/images/og-image.png') }}">
    <meta name="twitter:card" content="summary_large_image">
    <link rel="preload" href="/fonts/jakarta-latin.woff2" as="font" type="font/woff2" crossorigin>
    <link rel="preload" href="/fonts/inter-latin-400.woff2" as="font" type="font/woff2" crossorigin>
    <style>
        /* Fonts (SIL OFL 1.1, self-hosted): Plus Jakarta Sans for headings and UI, Inter for body. */
        @font-face { font-family: "Jakarta"; src: url(/fonts/jakarta-latin.woff2) format("woff2"); font-weight: 200 800; font-display: swap;
            unicode-range: U+0000-00FF, U+0131, U+0152-0153, U+02BB-02BC, U+02C6, U+02DA, U+02DC, U+0304, U+0308, U+0329, U+2000-206F, U+20AC, U+2122, U+2191, U+2193, U+2212, U+2215, U+FEFF, U+FFFD; }
        @font-face { font-family: "Jakarta"; src: url(/fonts/jakarta-latin-ext.woff2) format("woff2"); font-weight: 200 800; font-display: swap;
            unicode-range: U+0100-02BA, U+02BD-02C5, U+02C7-02CC, U+02CE-02D7, U+02DD-02FF, U+1D00-1DBF, U+1E00-1E9F, U+1EF2-1EFF, U+2020, U+20A0-20AB, U+20AD-20C4, U+2113, U+2C60-2C7F, U+A720-A7FF; }
        @font-face { font-family: "Inter"; src: url(/fonts/inter-latin-400.woff2) format("woff2"); font-weight: 400; font-display: swap; }
        @font-face { font-family: "Inter"; src: url(/fonts/inter-latin-500.woff2) format("woff2"); font-weight: 500; font-display: swap; }
        @font-face { font-family: "Inter"; src: url(/fonts/inter-latin-600.woff2) format("woff2"); font-weight: 600 700; font-display: swap; }

        /* Brand tokens: design/brand/colors/palette.json (official colours only). */
        :root {
            --navy: #153746; --dark-navy: #102B38; --teal: #19B6A4; --lime: #B9DE72; --coral: #FF806B;
            --off-white: #F6F8F4; --white: #FFFFFF; --light-teal: #E4F7F3; --pale-green: #EFF7DF; --light-coral: #FFEAE5;
            --text: #153746; --muted: #647782; --border: #E2EAE7;
            --shadow: 0 1px 2px rgba(21,55,70,.04), 0 10px 30px -12px rgba(21,55,70,.14);
            --shadow-lg: 0 40px 80px -30px rgba(16,43,56,.45);
            --radius: 24px;
            --heading: "Jakarta", system-ui, -apple-system, "Segoe UI", Roboto, sans-serif;
            --body: "Inter", system-ui, -apple-system, "Segoe UI", Roboto, sans-serif;
        }
        * { box-sizing: border-box; }
        html { scroll-behavior: smooth; scroll-padding-top: 84px; }
        body { margin: 0; font: 16px/1.6 var(--body); background: var(--off-white); color: var(--text); -webkit-font-smoothing: antialiased; overflow-x: hidden; }
        a { color: var(--navy); text-decoration-color: var(--teal); text-decoration-thickness: 2px; text-underline-offset: 3px; }
        img, svg { display: block; }
        :focus-visible { outline: 3px solid var(--teal); outline-offset: 3px; border-radius: 6px; }
        .wrap { max-width: 1180px; margin: 0 auto; padding: 0 24px; }
        h1, h2, h3, h4 { font-family: var(--heading); letter-spacing: -0.025em; line-height: 1.1; margin: 0; color: var(--navy); }
        h1 { font-size: clamp(40px, 6.4vw, 68px); font-weight: 800; }
        h2 { font-size: clamp(30px, 4.2vw, 46px); font-weight: 800; }
        h3 { font-size: 20px; font-weight: 700; letter-spacing: -0.01em; line-height: 1.3; }
        .lead { font-size: clamp(17px, 1.9vw, 19px); color: var(--muted); max-width: 620px; }
        .kicker { display: inline-flex; align-items: center; gap: 8px; font: 700 13px/1 var(--heading); letter-spacing: .08em; text-transform: uppercase; color: var(--navy); padding: 8px 12px; border-radius: 999px; background: var(--light-teal); }
        .kicker::before { content: ""; width: 7px; height: 7px; border-radius: 50%; background: var(--teal); }

        /* Buttons: teal fill + navy label (AA contrast), navy outline for secondary. */
        .btn { display: inline-flex; align-items: center; justify-content: center; gap: 8px; min-height: 48px; padding: 12px 24px; border-radius: 999px; font: 700 15.5px/1 var(--heading); text-decoration: none; transition: transform .2s, box-shadow .2s, background .2s; cursor: pointer; border: 0; }
        .btn:hover { transform: translateY(-1px); }
        .btn.primary { background: var(--teal); color: var(--navy); box-shadow: 0 10px 24px -12px rgba(25,182,164,.9); }
        .btn.primary:hover { box-shadow: 0 14px 30px -12px rgba(25,182,164,1); }
        .btn.secondary { background: transparent; color: var(--navy); box-shadow: inset 0 0 0 2px var(--teal); }
        .btn.dark { background: var(--navy); color: #fff; }
        .link-arrow { display: inline-flex; align-items: center; gap: 6px; font: 700 15px/1 var(--heading); color: var(--navy); text-decoration: none; }
        .link-arrow .ico { color: var(--teal); }

        /* Header */
        .nav { position: sticky; top: 0; z-index: 50; background: rgba(246,248,244,.86); backdrop-filter: saturate(1.4) blur(14px); -webkit-backdrop-filter: saturate(1.4) blur(14px); border-bottom: 1px solid var(--border); }
        .nav .wrap { display: flex; align-items: center; justify-content: space-between; gap: 16px; height: 72px; }
        .logo { display: inline-flex; align-items: center; gap: 10px; text-decoration: none; color: var(--navy); }
        .wordmark { font: 800 23px/1 var(--heading); letter-spacing: -0.03em; }
        .wordmark .fit { color: var(--teal); }
        .logo.dark { color: #fff; }
        .menu { display: flex; align-items: center; gap: 26px; }
        .menu a:not(.btn) { color: var(--navy); text-decoration: none; font: 600 15px/1 var(--heading); opacity: .85; }
        .menu a:not(.btn):hover { opacity: 1; color: var(--navy); text-decoration: underline; text-decoration-color: var(--teal); }
        .menu .btn { min-height: 44px; padding: 10px 20px; }
        .nav-toggle { display: none; }
        @media (max-width: 880px) {
            .menu { display: none; }
            .nav-toggle { display: block; position: relative; }
            .nav-toggle summary { list-style: none; cursor: pointer; display: grid; place-items: center; width: 46px; height: 46px; border-radius: 14px; border: 1px solid var(--border); background: #fff; color: var(--navy); }
            .nav-toggle summary::-webkit-details-marker { display: none; }
            .nav-toggle[open] .menu { display: flex; position: absolute; right: 0; top: 56px; flex-direction: column; align-items: stretch; gap: 4px; width: min(86vw, 300px); padding: 12px; background: #fff; border: 1px solid var(--border); border-radius: 20px; box-shadow: var(--shadow-lg); }
            .nav-toggle[open] .menu a:not(.btn) { padding: 12px 12px; border-radius: 12px; }
            .nav-toggle[open] .menu a:not(.btn):hover { background: var(--light-teal); text-decoration: none; }
            .nav-toggle[open] .menu .btn { margin-top: 6px; }
        }
        .sr-only { position: absolute; width: 1px; height: 1px; padding: 0; margin: -1px; overflow: hidden; clip: rect(0 0 0 0); white-space: nowrap; border: 0; }

        /* Waitlist form (partials/waitlist-form) */
        .waitlist { max-width: 540px; scroll-margin-top: 100px; }
        .wl-platforms { border: 0; padding: 4px; margin: 0 0 12px; display: inline-flex; gap: 4px; border-radius: 999px; background: #fff; border: 1px solid var(--border); }
        .wl-platforms label { cursor: pointer; }
        .wl-platforms input { position: absolute; opacity: 0; pointer-events: none; }
        .wl-platforms span { display: block; padding: 8px 16px; border-radius: 999px; font: 700 14px/1.2 var(--heading); color: var(--muted); transition: background .15s, color .15s; }
        .wl-platforms input:checked + span { background: var(--light-teal); color: var(--navy); }
        .wl-platforms input:focus-visible + span { outline: 3px solid var(--teal); outline-offset: 2px; }
        .wl-row { display: flex; gap: 8px; padding: 6px; border-radius: 999px; background: #fff; border: 1px solid var(--border); box-shadow: var(--shadow); }
        .wl-row:focus-within { border-color: var(--teal); box-shadow: 0 0 0 4px rgba(25,182,164,.18), var(--shadow); }
        .wl-row input { flex: 1; min-width: 0; border: 0; background: transparent; padding: 12px 16px; font: inherit; font-size: 16px; color: var(--navy); outline: none; }
        .wl-row input::placeholder { color: var(--muted); }
        .wl-row input[aria-invalid="true"] { text-decoration: underline wavy var(--coral); }
        .wl-row button { border: 0; cursor: pointer; padding: 12px 22px; border-radius: 999px; font: 700 15px/1 var(--heading); color: var(--navy); white-space: nowrap; background: var(--teal); transition: transform .15s; }
        .wl-row button:hover { transform: translateY(-1px); }
        .wl-hp { position: absolute; left: -10000px; width: 1px; height: 1px; overflow: hidden; }
        .wl-msg { margin: 10px 4px 0; padding: 10px 14px; border-radius: 12px; background: var(--light-coral); border-left: 4px solid var(--coral); color: var(--navy); font-weight: 600; font-size: 14px; }
        .wl-fine { margin: 10px 8px 0; font-size: 13px; color: var(--muted); }
        .wl-fine a { color: inherit; }
        .wl-done { display: flex; gap: 14px; align-items: center; padding: 16px 18px; border-radius: 20px; background: #fff; border: 1px solid var(--border); box-shadow: var(--shadow); }
        .wl-done b { display: block; font: 700 17px/1.3 var(--heading); } .wl-done div span { color: var(--muted); font-size: 14px; }
        .wl-tick { width: 44px; height: 44px; flex: none; border-radius: 14px; display: grid; place-items: center; color: var(--navy); background: var(--lime); }
        @media (max-width: 520px) { .wl-row { flex-direction: column; border-radius: 22px; } .wl-row button { padding: 15px; } }
        .on-dark .wl-platforms { background: rgba(255,255,255,.08); border-color: rgba(255,255,255,.16); }
        .on-dark .wl-platforms span { color: #E2EAE7; }
        .on-dark .wl-platforms input:checked + span { background: #fff; color: var(--navy); }
        .on-dark .wl-row { border-color: transparent; }
        .on-dark .wl-fine { color: #E2EAE7; }

        /* Footer (Dark Navy) */
        footer.site { background: var(--dark-navy); color: #E2EAE7; padding: 64px 0 28px; margin-top: 40px; font-size: 14.5px; }
        footer.site a { color: #E2EAE7; text-decoration: none; }
        footer.site a:hover { color: #fff; text-decoration: underline; text-decoration-color: var(--teal); }
        .foot-grid { display: grid; grid-template-columns: 1.4fr repeat(3, 1fr); gap: 40px; }
        .foot-grid p { margin: 16px 0 0; max-width: 340px; color: #E2EAE7; }
        .foot-grid h4 { color: #fff; font-size: 14px; letter-spacing: .06em; text-transform: uppercase; margin-bottom: 14px; }
        .foot-grid ul { list-style: none; margin: 0; padding: 0; display: grid; gap: 10px; }
        .foot-base { margin-top: 48px; padding-top: 22px; border-top: 1px solid rgba(226,234,231,.14); display: flex; justify-content: space-between; flex-wrap: wrap; gap: 10px 24px; font-size: 13.5px; color: #E2EAE7; }
        .foot-base a { text-decoration: underline; text-decoration-color: var(--teal); }
        @media (max-width: 860px) { .foot-grid { grid-template-columns: 1fr 1fr; } .foot-grid > :first-child { grid-column: 1 / -1; } }

        .ico { vertical-align: middle; flex: none; }
        @media (prefers-reduced-motion: reduce) { *, *::before, *::after { animation: none !important; transition: none !important; } html { scroll-behavior: auto; } }
        @yield('styles')
    </style>
</head>
<body>
<a class="sr-only" href="#main">Skip to content</a>
<header class="nav">
    <div class="wrap">
        @include('site.partials.logo')
        @php
            $links = [
                ['#features', 'Features'], ['#how', 'How it works'], ['#tracking', 'Health tracking'],
                ['#privacy', 'Privacy'], ['#faq', 'FAQ'],
            ];
        @endphp
        <nav class="menu" aria-label="Main">
            @foreach ($links as [$href, $label])<a href="{{ route('home') }}{{ $href }}">{{ $label }}</a>@endforeach
            <a class="btn primary" href="{{ route('home') }}#join">Get early access</a>
        </nav>
        {{-- Mobile menu: a native disclosure, keyboard and screen-reader friendly, no JS. --}}
        <details class="nav-toggle">
            <summary aria-label="Menu">@include('site.partials.icon', ['name' => 'menu', 'size' => 22])</summary>
            <nav class="menu" aria-label="Main (mobile)">
                @foreach ($links as [$href, $label])<a href="{{ route('home') }}{{ $href }}">{{ $label }}</a>@endforeach
                <a class="btn primary" href="{{ route('home') }}#join">Get early access</a>
            </nav>
        </details>
    </div>
</header>
<main id="main">@yield('content')</main>
<footer class="site">
    <div class="wrap">
        <div class="foot-grid">
            <div>
                @include('site.partials.logo', ['dark' => true])
                <p>Your Health. Your Voice. Your Journey. Log meals, workouts, water and sleep by speaking, and see your health data in one calm place. A tracking and habit tool, not medical advice.</p>
            </div>
            <div>
                <h4>Product</h4>
                <ul>
                    <li><a href="{{ route('home') }}#features">Features</a></li>
                    <li><a href="{{ route('home') }}#how">How it works</a></li>
                    <li><a href="{{ route('home') }}#tracking">Health tracking</a></li>
                    <li><a href="{{ route('home') }}#faq">FAQ</a></li>
                </ul>
            </div>
            <div>
                <h4>Company</h4>
                <ul>
                    <li><a href="https://dneco.io/" rel="noopener">DNE Technology Consultants INC.</a></li>
                    <li><a href="{{ route('home') }}#join">Get early access</a></li>
                </ul>
            </div>
            <div>
                <h4>Legal</h4>
                <ul>
                    <li><a href="{{ route('privacy') }}">Privacy Policy</a></li>
                    <li><a href="{{ route('terms') }}">Terms of Use</a></li>
                    <li><a href="{{ route('consumer-health') }}">Consumer Health Data Privacy</a></li>
                </ul>
            </div>
        </div>
        <div class="foot-base">
            <span>© {{ now()->year }} {{ config('app.name') }} · A DNE Technology Consultants INC. Product</span>
            <span>Designed, Developed &amp; Powered by <a href="https://dneco.io/" rel="noopener">DNE Technology Consultants INC.</a></span>
        </div>
    </div>
</footer>
</body>
</html>

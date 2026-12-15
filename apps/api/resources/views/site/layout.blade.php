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
    <meta name="theme-color" content="#0E9F6E">
    <meta property="og:type" content="website">
    <meta property="og:site_name" content="{{ config('app.name') }}">
    <meta property="og:title" content="@yield('title', config('app.name'))">
    <meta property="og:description" content="@yield('description', 'Log meals, workouts, water and sleep in one sentence. English, Hindi or Hinglish.')">
    <meta property="og:image" content="{{ url('/images/og-image.png') }}">
    <meta name="twitter:card" content="summary_large_image">
    <link rel="preload" href="/fonts/jakarta-latin.woff2" as="font" type="font/woff2" crossorigin>
    <style>
        @font-face { font-family: "Jakarta"; src: url(/fonts/jakarta-latin.woff2) format("woff2"); font-weight: 200 800; font-display: swap;
            unicode-range: U+0000-00FF, U+0131, U+0152-0153, U+02BB-02BC, U+02C6, U+02DA, U+02DC, U+0304, U+0308, U+0329, U+2000-206F, U+20AC, U+2122, U+2191, U+2193, U+2212, U+2215, U+FEFF, U+FFFD; }
        @font-face { font-family: "Jakarta"; src: url(/fonts/jakarta-latin-ext.woff2) format("woff2"); font-weight: 200 800; font-display: swap;
            unicode-range: U+0100-02BA, U+02BD-02C5, U+02C7-02CC, U+02CE-02D7, U+02DD-02FF, U+1D00-1DBF, U+1E00-1E9F, U+1EF2-1EFF, U+2020, U+20A0-20AB, U+20AD-20C4, U+2113, U+2C60-2C7F, U+A720-A7FF; }

        /* Brand: design/brand/colors/palette.json */
        :root {
            --primary: #0E9F6E; --primary-2: #22C58B; --primary-deep: #0A7F58; --on-primary: #fff;
            --accent: #FF8A3D; --sky: #3B82F6; --violet: #8B5CF6; --sun: #F59E0B;
            --bg: #F7F9F8; --surface: #FFFFFF; --surface-2: #F1F5F3; --text: #0B1B14; --muted: #5B6B64;
            --line: rgba(11, 27, 20, .08); --tint: #E7F6F0; --glass: rgba(255, 255, 255, .72);
            --shadow: 0 1px 2px rgba(11,27,20,.04), 0 12px 32px rgba(11,27,20,.08);
            --shadow-lg: 0 30px 80px -20px rgba(10, 80, 56, .35);
            --radius: 24px;
        }
        @media (prefers-color-scheme: dark) {
            :root {
                --primary: #34D399; --primary-2: #6EE7B7; --primary-deep: #10B981; --on-primary: #022C1E;
                --bg: #07100D; --surface: #0F1A16; --surface-2: #13211C; --text: #E8F0EC; --muted: #93A69D;
                --line: rgba(255, 255, 255, .08); --tint: #11271F; --glass: rgba(15, 26, 22, .7);
                --shadow: 0 1px 2px rgba(0,0,0,.3), 0 12px 32px rgba(0,0,0,.35);
                --shadow-lg: 0 30px 80px -20px rgba(0, 0, 0, .7);
            }
        }
        * { box-sizing: border-box; }
        html { scroll-behavior: smooth; }
        body { margin: 0; font: 16px/1.6 "Jakarta", system-ui, -apple-system, "Segoe UI", Roboto, sans-serif; background: var(--bg); color: var(--text); -webkit-font-smoothing: antialiased; overflow-x: hidden; }
        a { color: var(--primary); }
        img, svg { display: block; }
        .wrap { max-width: 1160px; margin: 0 auto; padding: 0 24px; }
        h1, h2, h3 { letter-spacing: -0.03em; line-height: 1.08; margin: 0; }
        h1 { font-size: clamp(42px, 7vw, 76px); font-weight: 800; }
        h2 { font-size: clamp(32px, 4.6vw, 52px); font-weight: 800; }
        h3 { font-size: 20px; font-weight: 700; letter-spacing: -0.015em; line-height: 1.25; }
        .lead { font-size: clamp(17px, 2vw, 20px); color: var(--muted); max-width: 600px; }
        .eyebrow { display: inline-flex; align-items: center; gap: 8px; padding: 6px 14px 6px 10px; border-radius: 999px; background: var(--glass); border: 1px solid var(--line); font-size: 14px; font-weight: 600; color: var(--text); backdrop-filter: blur(10px); }
        .eyebrow .live { width: 8px; height: 8px; border-radius: 50%; background: var(--primary); box-shadow: 0 0 0 0 rgba(14,159,110,.6); animation: ping 2s infinite; }
        @keyframes ping { 70% { box-shadow: 0 0 0 10px rgba(14,159,110,0); } 100% { box-shadow: 0 0 0 0 rgba(14,159,110,0); } }
        .grad { background: linear-gradient(100deg, var(--primary-deep), var(--primary-2) 60%, var(--accent)); -webkit-background-clip: text; background-clip: text; color: transparent; }

        /* Nav */
        .nav { position: sticky; top: 0; z-index: 50; backdrop-filter: saturate(1.6) blur(16px); -webkit-backdrop-filter: saturate(1.6) blur(16px); background: color-mix(in srgb, var(--bg) 78%, transparent); border-bottom: 1px solid var(--line); }
        .nav .wrap { display: flex; align-items: center; justify-content: space-between; height: 68px; }
        .logo { display: flex; align-items: center; gap: 9px; text-decoration: none; color: var(--text); }
        .wordmark { font-weight: 800; font-size: 22px; letter-spacing: -0.04em; }
        .nav nav { display: flex; align-items: center; gap: 28px; }
        .nav nav a { color: var(--muted); text-decoration: none; font-weight: 600; font-size: 15px; }
        .nav nav a:hover { color: var(--text); }
        .nav nav a.btn { color: var(--bg); }
        .btn { display: inline-flex; align-items: center; gap: 8px; padding: 12px 22px; border-radius: 999px; background: var(--text); color: var(--bg); font-weight: 700; text-decoration: none; font-size: 15px; transition: transform .2s, box-shadow .2s; }
        .btn:hover { transform: translateY(-1px); box-shadow: var(--shadow); }
        .btn.primary { background: linear-gradient(135deg, var(--primary-2), var(--primary-deep)); color: #fff; box-shadow: 0 10px 30px -10px rgba(14,159,110,.7); }
        @media (max-width: 760px) { .nav nav a:not(.btn) { display: none; } .nav .btn { padding: 10px 16px; } }

        /* Store buttons (no store badges until the apps are live) */
        .sr-only { position: absolute; width: 1px; height: 1px; padding: 0; margin: -1px; overflow: hidden; clip: rect(0 0 0 0); white-space: nowrap; border: 0; }

        /* Waitlist form (partials/waitlist-form) */
        .waitlist { max-width: 520px; scroll-margin-top: 100px; }
        .wl-platforms { border: 0; padding: 4px; margin: 0 0 12px; display: inline-flex; gap: 4px; border-radius: 999px; background: var(--surface-2); border: 1px solid var(--line); }
        .wl-platforms label { cursor: pointer; }
        .wl-platforms input { position: absolute; opacity: 0; pointer-events: none; }
        .wl-platforms span { display: block; padding: 7px 16px; border-radius: 999px; font-weight: 700; font-size: 14px; color: var(--muted); transition: background .15s, color .15s; }
        .wl-platforms input:checked + span { background: var(--surface); color: var(--text); box-shadow: var(--shadow); }
        .wl-platforms input:focus-visible + span { outline: 2px solid var(--primary); outline-offset: 2px; }
        .wl-row { display: flex; gap: 8px; padding: 6px; border-radius: 18px; background: var(--surface); border: 1px solid var(--line); box-shadow: var(--shadow); }
        .wl-row:focus-within { border-color: var(--primary); box-shadow: 0 0 0 4px color-mix(in srgb, var(--primary) 18%, transparent), var(--shadow); }
        .wl-row input { flex: 1; min-width: 0; border: 0; background: transparent; padding: 12px 14px; font: inherit; font-size: 16px; color: var(--text); outline: none; }
        .wl-row input::placeholder { color: var(--muted); opacity: .8; }
        .wl-row input[aria-invalid="true"] { color: #DC2626; }
        .wl-row button { border: 0; cursor: pointer; padding: 12px 22px; border-radius: 13px; font: inherit; font-weight: 700; font-size: 15px; color: #fff; white-space: nowrap; background: linear-gradient(135deg, var(--primary-2), var(--primary-deep)); box-shadow: 0 10px 24px -10px rgba(14,159,110,.8); transition: transform .15s; }
        .wl-row button:hover { transform: translateY(-1px); }
        .wl-hp { position: absolute; left: -10000px; width: 1px; height: 1px; overflow: hidden; }
        .wl-msg { margin: 10px 4px 0; color: #DC2626; font-weight: 600; font-size: 14px; }
        .wl-fine { margin: 10px 4px 0; font-size: 13px; color: var(--muted); }
        .wl-fine a { color: inherit; }
        .wl-done { display: flex; gap: 14px; align-items: center; padding: 16px 18px; border-radius: 18px; background: var(--surface); border: 1px solid var(--line); box-shadow: var(--shadow); }
        .wl-done b { display: block; font-size: 17px; } .wl-done div span { color: var(--muted); font-size: 14px; }
        .wl-tick { width: 44px; height: 44px; flex: none; border-radius: 14px; display: grid; place-items: center; color: #fff; background: linear-gradient(135deg, var(--primary-2), var(--primary-deep)); }
        @media (max-width: 480px) { .wl-row { flex-direction: column; } .wl-row button { padding: 14px; } }
        /* On the green CTA band */
        .on-dark .wl-platforms { background: rgba(255,255,255,.14); border-color: rgba(255,255,255,.2); }
        .on-dark .wl-platforms span { color: rgba(255,255,255,.85); }
        .on-dark .wl-platforms input:checked + span { background: #fff; color: #0B1B14; }
        .on-dark .wl-row, .on-dark .wl-done { background: #fff; border-color: transparent; }
        .on-dark .wl-row input { color: #0B1B14; } .on-dark .wl-row input::placeholder { color: #5B6B64; }
        .on-dark .wl-row button { background: #0B1B14; box-shadow: none; }
        .on-dark .wl-msg { color: #FFE4E4; } .on-dark .wl-fine { color: rgba(255,255,255,.8); }
        .on-dark .wl-done b { color: #0B1B14; } .on-dark .wl-done div span { color: #5B6B64; }

        /* Footer */
        footer.site { border-top: 1px solid var(--line); padding: 40px 0 48px; color: var(--muted); font-size: 14px; }
        footer.site .wrap { display: flex; justify-content: space-between; align-items: center; flex-wrap: wrap; gap: 18px; }
        footer.site nav { display: flex; gap: 22px; }
        footer.site nav a { color: var(--muted); text-decoration: none; font-weight: 600; }
        footer.site nav a:hover { color: var(--text); }
        footer.site p { margin: 6px 0 0; }

        .ico { vertical-align: middle; flex: none; }
        @media (prefers-reduced-motion: reduce) { *, *::before, *::after { animation: none !important; transition: none !important; } html { scroll-behavior: auto; } }
        @yield('styles')
    </style>
</head>
<body>
<header class="nav">
    <div class="wrap">
        @include('site.partials.logo', ['id' => 'nav'])
        <nav aria-label="Main">
            <a href="{{ route('home') }}#features">Features</a>
            <a href="{{ route('home') }}#how">How it works</a>
            <a href="{{ route('home') }}#faq">FAQ</a>
            <a class="btn" href="{{ route('home') }}#join">Join the waitlist</a>
        </nav>
    </div>
</header>
<main>@yield('content')</main>
<footer class="site">
    <div class="wrap">
        <div>
            @include('site.partials.logo', ['id' => 'foot'])
            <p>© {{ now()->year }} {{ config('legal.company') }}. A tracking and habit tool, not medical advice.</p>
        </div>
        <nav aria-label="Legal">
            <a href="{{ route('home') }}#how">How it works</a>
            <a href="{{ route('privacy') }}">Privacy</a>
            <a href="{{ route('terms') }}">Terms</a>
            <a href="{{ route('consumer-health') }}">Consumer Health Data Privacy</a>
        </nav>
    </div>
</footer>
</body>
</html>

<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>@yield('title', config('app.name'))</title>
    <meta name="description" content="@yield('description', 'Log meals, workouts, water and sleep in one sentence. English, Hindi or Hinglish.')">
    <link rel="icon" href="/favicon.ico" sizes="any">
    <link rel="icon" type="image/png" sizes="32x32" href="/images/favicon-32.png">
    <link rel="apple-touch-icon" href="/images/apple-touch-icon.png">
    <meta name="theme-color" content="#0E9F6E">
    <style>
        /* Colours from design/brand/colors/palette.json */
        :root {
            --primary: #0E9F6E; --on-primary: #FFFFFF; --secondary: #FF8A3D;
            --bg: #F7F9F8; --surface: #FFFFFF; --text: #111827; --muted: #6B7280;
            --line: #E5E7EB; --tint: #E7F6F0;
        }
        @media (prefers-color-scheme: dark) {
            :root {
                --primary: #34D399; --on-primary: #003822; --secondary: #FFB27A;
                --bg: #0B1210; --surface: #121A17; --text: #E5E7EB; --muted: #9CA3AF;
                --line: #1F2A26; --tint: #12261E;
            }
        }
        * { box-sizing: border-box; }
        body { margin: 0; font: 16px/1.6 system-ui, -apple-system, "Segoe UI", Roboto, sans-serif; background: var(--bg); color: var(--text); }
        a { color: var(--primary); }
        .wrap { max-width: 1040px; margin: 0 auto; padding: 0 20px; }
        header.nav { display: flex; align-items: center; justify-content: space-between; padding: 18px 0; }
        .brand { display: flex; align-items: center; gap: 10px; font-weight: 700; font-size: 20px; color: var(--text); text-decoration: none; }
        .brand img { width: 36px; height: 36px; border-radius: 9px; }
        header.nav nav a, footer nav a { margin-left: 20px; color: var(--muted); text-decoration: none; font-weight: 500; }
        header.nav nav a:hover, header.nav nav a[aria-current="page"], footer nav a:hover { color: var(--text); }
        .btn { display: inline-block; padding: 12px 22px; border-radius: 999px; background: var(--primary); color: var(--on-primary); font-weight: 600; text-decoration: none; }
        .btn.ghost { background: transparent; color: var(--text); border: 1px solid var(--line); }
        h1 { font-size: clamp(34px, 6vw, 54px); line-height: 1.1; margin: 0 0 18px; letter-spacing: -0.02em; }
        h2 { font-size: clamp(24px, 3.5vw, 32px); margin: 0 0 12px; letter-spacing: -0.01em; }
        h3 { font-size: 18px; margin: 0 0 6px; }
        .lead { font-size: 19px; color: var(--muted); max-width: 620px; }
        section { padding: 56px 0; }
        .grid { display: grid; gap: 18px; grid-template-columns: repeat(auto-fit, minmax(230px, 1fr)); }
        .card { background: var(--surface); border: 1px solid var(--line); border-radius: 16px; padding: 22px; }
        .card p { margin: 0; color: var(--muted); }
        .pill { display: inline-block; padding: 4px 12px; border-radius: 999px; background: var(--tint); color: var(--primary); font-size: 13px; font-weight: 600; }
        footer { border-top: 1px solid var(--line); padding: 26px 0 40px; color: var(--muted); font-size: 14px; }
        footer .wrap { display: flex; justify-content: space-between; flex-wrap: wrap; gap: 10px; }
        footer nav a { margin: 0 16px 0 0; }
        .ico { vertical-align: middle; flex: none; }
        @media (max-width: 560px) { header.nav nav a { margin-left: 14px; } section { padding: 40px 0; } }
        @yield('styles')
    </style>
</head>
<body>
<div class="wrap">
    <header class="nav">
        <a class="brand" href="{{ route('home') }}"><img src="/images/app-icon.png" alt="">{{ config('app.name') }}</a>
        <nav>
            <a href="{{ route('home') }}" @if (request()->routeIs('home')) aria-current="page" @endif>Home</a>
            <a href="{{ route('intro') }}" @if (request()->routeIs('intro')) aria-current="page" @endif>How it works</a>
        </nav>
    </header>
</div>
<main>@yield('content')</main>
<footer>
    <div class="wrap">
        <span>© {{ now()->year }} {{ config('legal.company') }}. {{ config('app.name') }} is a tracking and habit tool, not medical advice.</span>
        <nav aria-label="Legal">
            <a href="{{ route('intro') }}">How it works</a>
            <a href="{{ route('privacy') }}">Privacy</a>
            <a href="{{ route('terms') }}">Terms</a>
        </nav>
    </div>
</footer>
</body>
</html>

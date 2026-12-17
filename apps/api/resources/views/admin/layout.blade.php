<!doctype html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="robots" content="noindex, nofollow">
    <title>@yield('title') · {{ config('app.name') }} admin</title>
    <link rel="icon" href="/favicon.svg" type="image/svg+xml">
    <style>
        @font-face { font-family: "Jakarta"; src: url(/fonts/jakarta-latin.woff2) format("woff2"); font-weight: 200 800; font-display: swap; }
        :root { --ink: #153746; --muted: #647782; --line: #E2EAE7; --bg: #F6F8F4; --card: #fff; --brand: #153746; --brand2: #19B6A4; --tint: #E4F7F3; --warn: #B54708; --bad: #B42318; }
        * { box-sizing: border-box; }
        body { margin: 0; font: 15px/1.5 "Jakarta", system-ui, sans-serif; color: var(--ink); background: var(--bg); }
        a { color: var(--brand); }
        header { background: var(--card); border-bottom: 1px solid var(--line); }
        .bar { max-width: 1180px; margin: 0 auto; padding: 12px 20px; display: flex; gap: 20px; align-items: center; flex-wrap: wrap; }
        .brand { font-weight: 800; color: var(--ink); text-decoration: none; display: flex; gap: 8px; align-items: center; }
        .brand img { width: 26px; height: 26px; }
        .brand small { font-weight: 600; color: var(--muted); }
        nav { display: flex; gap: 4px; flex: 1; flex-wrap: wrap; }
        nav a { padding: 6px 12px; border-radius: 999px; color: var(--muted); text-decoration: none; font-weight: 600; }
        nav a.on, nav a:hover { background: var(--tint); color: var(--brand); }
        .who { color: var(--muted); font-size: 13px; display: flex; gap: 10px; align-items: center; }
        main { max-width: 1180px; margin: 0 auto; padding: 24px 20px 64px; }
        h1 { font-size: 26px; margin: 0 0 4px; letter-spacing: -.02em; }
        h2 { font-size: 17px; margin: 28px 0 10px; }
        .sub { color: var(--muted); margin: 0 0 20px; }
        .grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(200px, 1fr)); gap: 12px; }
        .card { background: var(--card); border: 1px solid var(--line); border-radius: 14px; padding: 16px; }
        .kpi b { display: block; font-size: 28px; letter-spacing: -.02em; }
        .kpi span { color: var(--muted); font-size: 13px; }
        table { width: 100%; border-collapse: collapse; background: var(--card); border: 1px solid var(--line); border-radius: 14px; overflow: hidden; }
        th, td { text-align: left; padding: 10px 12px; border-bottom: 1px solid var(--line); vertical-align: top; }
        th { font-size: 12px; text-transform: uppercase; letter-spacing: .04em; color: var(--muted); background: #F6F8F4; }
        tr:last-child td { border-bottom: 0; }
        tr.total td { font-weight: 700; background: #F6F8F4; }
        td.num, th.num { text-align: right; font-variant-numeric: tabular-nums; }
        .pill { display: inline-block; padding: 1px 8px; border-radius: 999px; font-size: 12px; font-weight: 600; background: #EFF2F1; color: var(--muted); }
        .pill.ok { background: var(--tint); color: var(--brand); } .pill.bad { background: #FFEAE5; color: var(--bad); }
        form.inline { display: inline; }
        input, select { font: inherit; padding: 8px 10px; border: 1px solid #CFDBD7; border-radius: 10px; background: #fff; min-width: 0; }
        input:focus, select:focus { outline: 2px solid var(--brand2); outline-offset: 1px; }
        button, .btn { font: inherit; font-weight: 700; padding: 8px 14px; border-radius: 10px; border: 0; background: var(--brand); color: #fff; cursor: pointer; text-decoration: none; display: inline-block; }
        button.ghost, .btn.ghost { background: transparent; color: var(--muted); border: 1px solid var(--line); }
        .row { display: flex; gap: 8px; flex-wrap: wrap; align-items: end; margin-bottom: 12px; }
        .row label { display: grid; gap: 4px; font-size: 13px; color: var(--muted); }
        .flash { padding: 10px 14px; border-radius: 10px; background: var(--tint); color: var(--brand); margin-bottom: 16px; }
        .errors { padding: 10px 14px; border-radius: 10px; background: #FFEAE5; color: var(--bad); margin-bottom: 16px; }
        .errors ul { margin: 0; padding-left: 18px; }
        .muted { color: var(--muted); } .small { font-size: 13px; }
        .pager { margin-top: 12px; display: flex; gap: 8px; align-items: center; }
    </style>
    @stack('head')
</head>
<body>
<header>
    <div class="bar">
        <a class="brand" href="{{ route('admin.dashboard') }}"><img src="/favicon.svg" alt=""> {{ config('app.name') }} <small>admin</small></a>
        @auth('web')
        <nav>
            @foreach (['dashboard' => 'Overview', 'metrics' => 'Beta metrics', 'users' => 'Users', 'waitlist' => 'Waitlist', 'foods' => 'Foods', 'api' => 'API console'] as $r => $label)
                <a href="{{ route('admin.'.$r) }}" @class(['on' => request()->routeIs('admin.'.$r.'*')])>{{ $label }}</a>
            @endforeach
        </nav>
        <div class="who">
            {{ auth('web')->user()->email }}
            <form class="inline" method="post" action="{{ route('admin.logout') }}">@csrf<button class="ghost" type="submit">Log out</button></form>
        </div>
        @endauth
    </div>
</header>
<main>
    @if (session('status'))<div class="flash" role="status">{{ session('status') }}</div>@endif
    @if ($errors->any())
        <div class="errors" role="alert"><ul>@foreach ($errors->all() as $e)<li>{{ $e }}</li>@endforeach</ul></div>
    @endif
    @yield('content')
</main>
</body>
</html>

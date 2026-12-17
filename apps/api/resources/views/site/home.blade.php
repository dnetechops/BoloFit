@extends('site.layout')

@section('title', config('app.name').' · Your Health. Your Voice. Your Journey.')
@section('description', 'Log meals, workouts, water and sleep by speaking, in English, Hindi or Hinglish. Steps, sleep and heart data from Apple Health or Health Connect. Calories from a real food database, never guessed.')

@section('styles')
    section { position: relative; }
    .block { padding: 96px 0; }
    .head { max-width: 720px; margin-bottom: 48px; }
    .head h2 { margin: 16px 0 14px; }
    .head.center { text-align: center; margin-inline: auto; }
    .head.center .lead { margin-inline: auto; }
    .demo-tag { display: inline-flex; align-items: center; gap: 6px; font: 700 11.5px/1 var(--heading); letter-spacing: .06em; text-transform: uppercase; color: var(--navy); background: var(--pale-green); border: 1px solid #DCEBC0; padding: 6px 10px; border-radius: 999px; }
    .card { background: #fff; border: 1px solid var(--border); border-radius: var(--radius); box-shadow: var(--shadow); }
    .badge { width: 48px; height: 48px; border-radius: 15px; display: grid; place-items: center; background: var(--light-teal); color: var(--navy); }
    .badge .ico { color: var(--navy); }
    .badge.lime { background: var(--pale-green); } .badge.coral { background: var(--light-coral); }

    /* ---------- Hero ---------- */
    .hero { padding: 64px 0 88px; overflow: hidden; isolation: isolate; }
    .hero::before { content: ""; position: absolute; inset: 0; z-index: -1;
        background: radial-gradient(560px 420px at 82% 28%, rgba(25,182,164,.20), transparent 70%),
                    radial-gradient(420px 320px at 96% 86%, rgba(185,222,114,.28), transparent 70%); }
    .hero .wrap { display: grid; grid-template-columns: 1.05fr .95fr; gap: 56px; align-items: center; }
    .hero h1 { margin: 20px 0 20px; }
    .hero h1 .t { color: var(--teal); }
    .hero .lead { margin: 0 0 28px; }
    .ctas { display: flex; gap: 12px; flex-wrap: wrap; margin-bottom: 28px; }
    .hero-note { margin-top: 18px; font-size: 14px; color: var(--muted); display: flex; gap: 18px; flex-wrap: wrap; }
    .hero-note span { display: inline-flex; align-items: center; gap: 6px; }
    .hero-note .ico { color: var(--teal); }
    @media (max-width: 940px) { .hero .wrap { grid-template-columns: 1fr; } .hero { padding: 36px 0 64px; } }

    /* ---------- Phone mockup (sample data) ---------- */
    .stage { position: relative; display: grid; place-items: center; min-height: 640px; }
    .phone { position: relative; width: 304px; height: 624px; border-radius: 50px; padding: 10px; background: var(--dark-navy); box-shadow: var(--shadow-lg), inset 0 0 0 2px rgba(255,255,255,.08); }
    .phone::before { content: ""; position: absolute; top: 20px; left: 50%; transform: translateX(-50%); width: 90px; height: 25px; border-radius: 20px; background: #000; z-index: 3; }
    .screen { position: relative; height: 100%; border-radius: 41px; overflow: hidden; background: var(--off-white); color: var(--navy); font-size: 12.5px; padding: 52px 16px 0; }
    .s-top { display: flex; align-items: center; gap: 7px; font: 800 17px/1 var(--heading); letter-spacing: -.02em; }
    .s-top .fit { color: var(--teal); }
    .s-hi { font: 700 17px/1.2 var(--heading); margin: 14px 0 10px; }
    .s-speak { display: flex; align-items: center; gap: 10px; padding: 13px 13px 13px 15px; border-radius: 18px; color: #fff; background: linear-gradient(90deg, var(--navy) 45%, var(--teal)); }
    .s-speak b { display: block; font: 700 14px/1.2 var(--heading); }
    .s-speak small { color: #E2EAE7; font-size: 10.5px; }
    .s-speak i { margin-left: auto; width: 38px; height: 38px; flex: none; border-radius: 50%; background: #fff; display: grid; place-items: center; color: var(--navy); }
    .s-tiles { display: grid; grid-template-columns: 1fr 1fr; gap: 8px; margin-top: 10px; }
    .s-tile { background: #fff; border: 1px solid var(--border); border-radius: 16px; padding: 10px; }
    .s-tile .b { width: 26px; height: 26px; border-radius: 9px; background: var(--light-teal); display: grid; place-items: center; }
    .s-tile b { display: block; font: 700 17px/1.1 var(--heading); margin-top: 7px; }
    .s-tile small { color: var(--muted); font-size: 10.5px; }
    .bar { height: 6px; border-radius: 6px; background: var(--light-teal); margin-top: 7px; overflow: hidden; }
    .bar i { display: block; height: 100%; border-radius: 6px; background: linear-gradient(90deg, var(--teal), var(--lime)); }
    .s-card { background: #fff; border: 1px solid var(--border); border-radius: 16px; padding: 10px 12px; margin-top: 8px; }
    .s-card h4 { font-size: 12px; margin-bottom: 4px; }
    .s-row { display: flex; justify-content: space-between; gap: 8px; padding: 3px 0; color: var(--navy); }
    .s-row span:last-child { color: var(--muted); }
    .s-nav { position: absolute; left: 0; right: 0; bottom: 0; height: 58px; background: #fff; border-top: 1px solid var(--border); display: flex; justify-content: space-around; align-items: center; color: var(--muted); }
    .s-nav .on { color: var(--navy); background: var(--light-teal); border-radius: 999px; padding: 5px 14px; }
    .float { position: absolute; display: flex; align-items: center; gap: 10px; padding: 11px 14px; border-radius: 18px; background: #fff; border: 1px solid var(--border); box-shadow: var(--shadow); font-size: 13px; }
    .float b { display: block; font: 700 14px/1.2 var(--heading); } .float small { color: var(--muted); }
    .float.f1 { top: 70px; left: -4px; } .float.f2 { bottom: 120px; right: -6px; }
    .stage .demo-tag { position: absolute; top: 10px; right: 20px; z-index: 4; }
    @media (max-width: 520px) { .float { display: none; } .stage { padding-top: 34px; } .stage .demo-tag { top: 0; right: 50%; transform: translateX(50%); } }
    @media (prefers-reduced-motion: no-preference) { .float.f1 { animation: bob 6s ease-in-out infinite; } .float.f2 { animation: bob 6s ease-in-out 3s infinite; } }
    @keyframes bob { 50% { transform: translateY(-8px); } }

    /* ---------- Connected health ---------- */
    .connected { padding: 40px 0; }
    .connected .card { display: grid; grid-template-columns: 1fr 1.4fr; gap: 32px; align-items: center; padding: 32px; }
    .connected h2 { font-size: clamp(24px, 3vw, 32px); }
    .sources { display: flex; gap: 10px; flex-wrap: wrap; margin-top: 16px; }
    .source { display: inline-flex; align-items: center; gap: 8px; padding: 10px 14px; border-radius: 14px; background: var(--off-white); border: 1px solid var(--border); font: 700 14px/1 var(--heading); }
    .metrics { display: flex; flex-wrap: wrap; gap: 8px; }
    .metric { display: inline-flex; align-items: center; gap: 7px; padding: 8px 12px; border-radius: 999px; background: var(--light-teal); font-size: 14px; font-weight: 500; }
    .metric .ico { color: var(--navy); }
    @media (max-width: 860px) { .connected .card { grid-template-columns: 1fr; } }

    /* ---------- Features ---------- */
    .features { display: grid; grid-template-columns: repeat(4, 1fr); gap: 18px; }
    .feature { padding: 26px; display: flex; flex-direction: column; gap: 12px; }
    .feature p { margin: 0; color: var(--muted); }
    .feature ul { margin: 4px 0 0; padding: 0; list-style: none; display: grid; gap: 6px; font-size: 14px; }
    .feature li { display: flex; gap: 8px; align-items: flex-start; }
    .feature li .ico { color: var(--teal); margin-top: 3px; }
    @media (max-width: 1040px) { .features { grid-template-columns: 1fr 1fr; } }
    @media (max-width: 600px) { .features { grid-template-columns: 1fr; } }

    /* ---------- How it works ---------- */
    .how { background: #fff; border-block: 1px solid var(--border); }
    .steps { display: grid; grid-template-columns: repeat(4, 1fr); gap: 18px; counter-reset: step; }
    .step { padding: 24px; border-radius: var(--radius); background: var(--off-white); border: 1px solid var(--border); }
    .step::before { counter-increment: step; content: counter(step); display: grid; place-items: center; width: 36px; height: 36px; border-radius: 12px; background: var(--navy); color: #fff; font: 800 16px/1 var(--heading); margin-bottom: 16px; }
    .step p { margin: 8px 0 0; color: var(--muted); font-size: 15px; }
    @media (max-width: 1040px) { .steps { grid-template-columns: 1fr 1fr; } }
    @media (max-width: 600px) { .steps { grid-template-columns: 1fr; } }

    /* ---------- Voice demo ---------- */
    .voice-grid { display: grid; grid-template-columns: repeat(3, 1fr); gap: 18px; }
    .say { padding: 22px; display: flex; flex-direction: column; gap: 14px; }
    .say .lang { display: flex; justify-content: space-between; align-items: center; }
    .say .lang b { font: 700 13px/1 var(--heading); letter-spacing: .06em; text-transform: uppercase; color: var(--muted); }
    .said { display: flex; gap: 10px; align-items: flex-start; padding: 14px; border-radius: 16px; color: #fff; background: linear-gradient(90deg, var(--navy) 55%, #1B5E68); font: 600 15.5px/1.45 var(--heading); }
    .said .mic { flex: none; width: 30px; height: 30px; border-radius: 50%; background: var(--teal); color: var(--navy); display: grid; place-items: center; }
    .items { display: grid; gap: 2px; }
    .item { display: flex; justify-content: space-between; gap: 10px; padding: 9px 2px; border-bottom: 1px dashed var(--border); font-size: 14.5px; }
    .item span:last-child { font-weight: 600; white-space: nowrap; }
    .item.total { border: 0; font-weight: 700; }
    .src { display: inline-flex; align-items: center; gap: 6px; font-size: 12.5px; color: var(--muted); }
    .src i { width: 8px; height: 8px; border-radius: 50%; background: var(--teal); }
    .review { margin-top: 28px; display: flex; gap: 12px; align-items: center; justify-content: center; color: var(--muted); font-size: 15px; text-align: center; }
    .review .ico { color: var(--teal); }
    @media (max-width: 960px) { .voice-grid { grid-template-columns: 1fr; max-width: 560px; margin: 0 auto; } }

    /* ---------- Dashboard preview ---------- */
    .tracking { background: linear-gradient(180deg, var(--off-white), #fff); }
    .dash { display: grid; grid-template-columns: repeat(4, 1fr); gap: 14px; }
    .m { padding: 18px; display: flex; flex-direction: column; gap: 6px; }
    .m .top { display: flex; justify-content: space-between; align-items: center; margin-bottom: 6px; }
    .m .src-tag { font-size: 11.5px; color: var(--muted); background: var(--off-white); border: 1px solid var(--border); border-radius: 999px; padding: 4px 8px; }
    .m b { font: 800 26px/1.1 var(--heading); letter-spacing: -.02em; }
    .m b small { font: 600 14px/1 var(--body); color: var(--muted); letter-spacing: 0; }
    .m > span { color: var(--muted); font-size: 14px; }
    .spark { margin-top: 6px; height: 36px; }
    .vit { display: grid; gap: 7px; margin-top: 4px; font-size: 13px; }
    .vit div { display: grid; grid-template-columns: 74px 1fr auto; gap: 8px; align-items: center; }
    .vit .bar { margin: 0; }
    .dash-note { margin-top: 20px; display: flex; flex-wrap: wrap; gap: 10px 18px; justify-content: space-between; align-items: center; color: var(--muted); font-size: 14px; }
    @media (max-width: 1040px) { .dash { grid-template-columns: 1fr 1fr; } }
    @media (max-width: 560px) { .dash { grid-template-columns: 1fr; } }

    /* ---------- Privacy ---------- */
    .trust { display: grid; grid-template-columns: repeat(4, 1fr); gap: 18px; }
    .trust .card { padding: 22px; }
    .trust h3 { font-size: 17px; margin: 14px 0 6px; }
    .trust p { margin: 0; color: var(--muted); font-size: 14.5px; }
    @media (max-width: 1040px) { .trust { grid-template-columns: 1fr 1fr; } }
    @media (max-width: 560px) { .trust { grid-template-columns: 1fr; } }

    /* ---------- App / CTA ---------- */
    .cta { position: relative; overflow: hidden; border-radius: 36px; padding: 64px 56px; color: #fff; background: var(--navy); display: grid; grid-template-columns: 1.2fr .8fr; gap: 40px; align-items: center; }
    .cta::after { content: ""; position: absolute; inset: auto -120px -160px auto; width: 460px; height: 460px; border-radius: 50%; background: radial-gradient(circle, rgba(25,182,164,.45), transparent 65%); pointer-events: none; }
    .cta h2 { color: #fff; }
    .cta p { color: #E2EAE7; font-size: 18px; max-width: 520px; margin: 14px 0 26px; }
    .stores { display: grid; gap: 12px; position: relative; z-index: 1; }
    .store { display: flex; align-items: center; gap: 14px; padding: 16px 18px; border-radius: 18px; background: rgba(255,255,255,.07); border: 1px solid rgba(255,255,255,.16); }
    .store b { display: block; font: 700 16px/1.2 var(--heading); } .store small { color: #E2EAE7; }
    .store .soon { margin-left: auto; font: 700 12px/1 var(--heading); color: var(--navy); background: var(--lime); padding: 6px 10px; border-radius: 999px; }
    @media (max-width: 900px) { .cta { grid-template-columns: 1fr; padding: 44px 26px; } }

    /* ---------- FAQ ---------- */
    .faq { max-width: 820px; margin: 0 auto; display: grid; gap: 12px; }
    .faq details { background: #fff; border: 1px solid var(--border); border-radius: 18px; padding: 4px 22px; }
    .faq details[open] { box-shadow: var(--shadow); }
    .faq summary { cursor: pointer; list-style: none; display: flex; justify-content: space-between; align-items: center; gap: 16px; padding: 16px 0; font: 700 17px/1.35 var(--heading); }
    .faq summary::-webkit-details-marker { display: none; }
    .faq summary::after { content: "+"; flex: none; width: 30px; height: 30px; border-radius: 50%; display: grid; place-items: center; background: var(--light-teal); font-size: 20px; line-height: 1; }
    .faq details[open] summary::after { content: "–"; }
    .faq details p { margin: 0 0 18px; color: var(--muted); }
@endsection

@section('content')
{{-- ================= Hero ================= --}}
<section class="hero">
    <div class="wrap">
        <div>
            <span class="kicker">Speak English, हिंदी or Hinglish</span>
            <h1>Your Health.<br>Your Voice.<br><span class="t">Your Journey.</span></h1>
            <p class="lead">Track your health, log your meals by simply speaking, understand your progress and build healthier habits with {{ config('app.name') }}.</p>
            <div class="ctas">
                <a class="btn primary" href="#join">Get early access @include('site.partials.icon', ['name' => 'arrow', 'size' => 18])</a>
                <a class="btn secondary" href="#features">Explore features</a>
            </div>
            @include('site.partials.waitlist-form', ['source' => 'hero'])
            <div class="hero-note">
                <span>@include('site.partials.icon', ['name' => 'lock', 'size' => 16]) Audio never stored</span>
                <span>@include('site.partials.icon', ['name' => 'heart', 'size' => 16]) Apple Health &amp; Health Connect, read-only</span>
            </div>
        </div>

        <div class="stage" aria-label="The {{ config('app.name') }} Today screen, with sample data">
            <span class="demo-tag">Sample data</span>
            <div class="phone">
                <div class="screen" aria-hidden="true">
                    <div class="s-top">@include('site.partials.mark', ['size' => 24])<span>Bolo<span class="fit">Fit</span></span></div>
                    <div class="s-hi">Hi Asha 👋</div>
                    <div class="s-speak"><div><b>Speak your food</b><small>Meals, workouts, water or sleep</small></div><i>@include('site.partials.icon', ['name' => 'voice-food-log', 'size' => 20])</i></div>
                    <div class="s-tiles">
                        @foreach ([['activity', '8,240', 'of 10,000 steps', 82], ['nutrition', '1,270', 'of 2,100 kcal', 60], ['water', '1,500', 'of 2,500 ml water', 60], ['sleep', '7h 20m', 'sleep last night', null]] as [$ic, $v, $l, $p])
                            <div class="s-tile"><span class="b">@include('site.partials.icon', ['name' => $ic, 'size' => 15])</span><b>{{ $v }}</b><small>{{ $l }}</small>@if ($p)<div class="bar"><i style="width:{{ $p }}%"></i></div>@endif</div>
                        @endforeach
                    </div>
                    <div class="s-card"><h4>Lunch</h4>
                        <div class="s-row"><span>2 roti, dal, curd, 1 egg</span><span>568 kcal</span></div>
                    </div>
                    <div class="s-card"><h4>Heart</h4>
                        <div class="s-row"><span>Resting</span><span>62 bpm · Watch</span></div>
                    </div>
                    <div class="s-nav">@foreach (['home', 'health-insights', 'voice-food-log', 'notification', 'profile'] as $i => $ic)<span class="{{ $i === 0 ? 'on' : '' }}">@include('site.partials.icon', ['name' => $ic, 'size' => 19])</span>@endforeach</div>
                </div>
            </div>
            <div class="float f1"><span class="badge lime">@include('site.partials.icon', ['name' => 'calories', 'size' => 22])</span><div><b>568 kcal</b><small>from the food database</small></div></div>
            <div class="float f2"><span class="badge">@include('site.partials.icon', ['name' => 'activity', 'size' => 22])</span><div><b>8,240 steps</b><small>synced from your watch</small></div></div>
        </div>
    </div>
</section>

{{-- ================= Connected health ================= --}}
<section class="connected" id="connected" aria-labelledby="connected-h">
    <div class="wrap">
        <div class="card">
            <div>
                <span class="kicker">Connected health</span>
                <h2 id="connected-h" style="margin-top:14px">Your watch and scale, already connected.</h2>
                <div class="sources">
                    <span class="source">@include('site.partials.icon', ['name' => 'heart', 'size' => 18]) Apple Health (iPhone)</span>
                    <span class="source">@include('site.partials.icon', ['name' => 'activity', 'size' => 18]) Health Connect (Android)</span>
                </div>
            </div>
            <div>
                <p style="margin:0 0 14px;color:var(--muted)">{{ config('app.name') }} <b style="color:var(--navy)">reads</b> what your phone already collects from Apple Watch, Garmin, Samsung, Fitbit, smart scales and more. It never writes to it.</p>
                <div class="metrics">
                    @foreach ([['activity', 'Steps & distance'], ['calories', 'Active energy'], ['heart-rate', 'Heart rate & HRV'], ['sleep', 'Sleep'], ['weight', 'Weight & body fat'], ['activity', 'Workouts'], ['blood-pressure', 'Blood pressure*'], ['spo2', 'SpO2*']] as [$ic, $l])
                        <span class="metric">@include('site.partials.icon', ['name' => $ic, 'size' => 17]) {{ $l }}</span>
                    @endforeach
                </div>
                <p style="margin:12px 0 0;font-size:13px;color:var(--muted)">* Vitals only after you turn them on, with their own consent.</p>
            </div>
        </div>
    </div>
</section>

{{-- ================= Features ================= --}}
<section class="block" id="features">
    <div class="wrap">
        <div class="head">
            <span class="kicker">Features</span>
            <h2>Everything about your health, in one calm place.</h2>
            <p class="lead">Most people quit tracking within two weeks because logging is a chore. {{ config('app.name') }} makes it one sentence.</p>
        </div>
        <div class="features">
            <article class="card feature">
                <span class="badge">@include('site.partials.icon', ['name' => 'heart-rate', 'size' => 24])</span>
                <h3>Smart Health Tracking</h3>
                <p>Steps, sleep, heart rate, weight and workouts from your phone and watch, next to what you logged.</p>
                <ul><li>@include('site.partials.icon', ['name' => 'check', 'size' => 16]) Weight and waist history</li><li>@include('site.partials.icon', ['name' => 'check', 'size' => 16]) Vitals, only if you turn them on</li></ul>
            </article>
            <article class="card feature">
                <span class="badge">@include('site.partials.icon', ['name' => 'report-scan', 'size' => 24])</span>
                <h3>Scan Your Health Reports</h3>
                <p>Photograph a lab report or open the PDF. Text is read on your phone, and you check every value before it's saved.</p>
                <ul><li>@include('site.partials.icon', ['name' => 'check', 'size' => 16]) Separate, explicit consent</li><li>@include('site.partials.icon', ['name' => 'check', 'size' => 16]) The file is never uploaded</li></ul>
            </article>
            <article class="card feature">
                <span class="badge">@include('site.partials.icon', ['name' => 'voice-food-log', 'size' => 24])</span>
                <h3>Speak Your Food</h3>
                <p>Say what you ate, drank or did. One sentence becomes meals, workouts, water and sleep, ready to check.</p>
                <ul><li>@include('site.partials.icon', ['name' => 'check', 'size' => 16]) English, Hindi or Hinglish</li><li>@include('site.partials.icon', ['name' => 'check', 'size' => 16]) Works offline, sends later</li></ul>
            </article>
            <article class="card feature">
                <span class="badge">@include('site.partials.icon', ['name' => 'health-insights', 'size' => 24])</span>
                <h3>Health Insights</h3>
                <p>Your week at a glance: daily totals and averages, vitamins and minerals from your meals, and charts for your vitals.</p>
                <ul><li>@include('site.partials.icon', ['name' => 'check', 'size' => 16]) Plain numbers, clear sources</li><li>@include('site.partials.icon', ['name' => 'check', 'size' => 16]) No diagnosis, no guesswork</li></ul>
            </article>
        </div>
    </div>
</section>

{{-- ================= How it works ================= --}}
<section class="block how" id="how">
    <div class="wrap">
        <div class="head center">
            <span class="kicker">How it works</span>
            <h2>Four steps. Seconds a day.</h2>
        </div>
        <div class="steps">
            <div class="step"><h3>Connect your health data</h3><p>Allow read-only access to Apple Health or Health Connect. Steps, sleep and workouts arrive on their own.</p></div>
            <div class="step"><h3>Speak or scan</h3><p>Tap the mic and say your meal, or scan a lab report. No searching, no portion pickers.</p></div>
            <div class="step"><h3>Check and understand</h3><p>Review the card, fix anything, save. Today and Week show your trends with clear sources.</p></div>
            <div class="step"><h3>Build the habit</h3><p>Reminders for meals, water, gym and sleep that skip themselves once you've logged.</p></div>
        </div>
    </div>
</section>

{{-- ================= Voice demo ================= --}}
<section class="block" id="voice">
    <div class="wrap">
        <div class="head center">
            <span class="kicker">Just say it. We'll log it.</span>
            <h2>Talk like you talk.</h2>
            <p class="lead">No commands to learn. Calories come from our food database, not from the AI, and foods we don't know are flagged, never guessed.</p>
        </div>
        @php
            $demos = [
                ['English', 'Two rotis, dal, curd and one boiled egg.', [['Roti × 2', '240 kcal'], ['Dal · 1 bowl', '150 kcal'], ['Curd · 1 bowl', '100 kcal'], ['Boiled egg × 1', '78 kcal']], '568 kcal'],
                ['हिंदी', 'नाश्ते में दो इडली और एक कटोरी सांभर खाया।', [['Idli × 2', '120 kcal'], ['Sambar · 1 bowl', '130 kcal'], ['Breakfast', 'meal slot']], '250 kcal'],
                ['Hinglish', 'Lunch mein poha aur chai, phir 30 minute walk kiya.', [['Poha · 1 plate', '250 kcal'], ['Chai · 1 cup', '80 kcal'], ['Walk', '30 min']], '330 kcal'],
            ];
        @endphp
        <div class="voice-grid">
            @foreach ($demos as [$lang, $said, $items, $total])
                <article class="card say">
                    <div class="lang"><b>{{ $lang }}</b><span class="demo-tag">Demo</span></div>
                    <div class="said"><span class="mic">@include('site.partials.icon', ['name' => 'voice-food-log', 'size' => 16])</span><span lang="{{ $lang === 'हिंदी' ? 'hi' : 'en' }}">“{{ $said }}”</span></div>
                    <div class="items">
                        @foreach ($items as [$name, $value])<div class="item"><span>{{ $name }}</span><span>{{ $value }}</span></div>@endforeach
                        <div class="item total"><span>Total</span><span>{{ $total }}</span></div>
                    </div>
                    <span class="src"><i></i>Calories: food database estimates · portions you can edit</span>
                </article>
            @endforeach
        </div>
        <p class="review">@include('site.partials.icon', ['name' => 'check', 'size' => 18]) You see every line before it's saved. Change a quantity, swap the meal, or remove an item.</p>
    </div>
</section>

{{-- ================= Dashboard preview ================= --}}
<section class="block tracking" id="tracking">
    <div class="wrap">
        <div class="head">
            <span class="kicker">Health tracking</span>
            <h2>See your numbers, with their sources.</h2>
            <p class="lead">Every value says where it came from: your watch, your scale, a report you scanned, or something you logged.</p>
        </div>
        <div class="dash">
            <div class="card m"><div class="top"><span class="badge">@include('site.partials.icon', ['name' => 'weight', 'size' => 22])</span><span class="src-tag">Smart scale</span></div><b>68.4 <small>kg</small></b><span>Weight · 30-day trend</span>
                <svg class="spark" viewBox="0 0 200 36" preserveAspectRatio="none" aria-hidden="true"><polyline fill="none" stroke="#19B6A4" stroke-width="2.5" stroke-linecap="round" points="0,10 25,12 50,11 75,16 100,15 125,20 150,22 175,24 200,27"/></svg></div>
            <div class="card m"><div class="top"><span class="badge coral">@include('site.partials.icon', ['name' => 'heart-rate', 'size' => 22])</span><span class="src-tag">Watch</span></div><b>62 <small>bpm</small></b><span>Resting heart rate</span>
                <svg class="spark" viewBox="0 0 200 36" preserveAspectRatio="none" aria-hidden="true"><polyline fill="none" stroke="#FF806B" stroke-width="2.5" stroke-linecap="round" points="0,20 25,16 50,22 75,18 100,21 125,15 150,19 175,17 200,18"/></svg></div>
            <div class="card m"><div class="top"><span class="badge">@include('site.partials.icon', ['name' => 'spo2', 'size' => 22])</span><span class="src-tag">Watch</span></div><b>97 <small>%</small></b><span>SpO2 · last reading</span></div>
            <div class="card m"><div class="top"><span class="badge">@include('site.partials.icon', ['name' => 'blood-pressure', 'size' => 22])</span><span class="src-tag">BP monitor</span></div><b>118/76 <small>mmHg</small></b><span>Blood pressure · 90-day chart</span></div>
            <div class="card m"><div class="top"><span class="badge">@include('site.partials.icon', ['name' => 'sleep', 'size' => 22])</span><span class="src-tag">Watch</span></div><b>7h 20m</b><span>Sleep last night</span><div class="bar"><i style="width:88%"></i></div></div>
            <div class="card m"><div class="top"><span class="badge lime">@include('site.partials.icon', ['name' => 'activity', 'size' => 22])</span><span class="src-tag">Phone</span></div><b>8,240</b><span>Steps · goal 10,000</span><div class="bar"><i style="width:82%"></i></div></div>
            <div class="card m"><div class="top"><span class="badge lime">@include('site.partials.icon', ['name' => 'calories', 'size' => 22])</span><span class="src-tag">You logged</span></div><b>1,270 <small>kcal</small></b><span>Eaten · goal 2,100</span><div class="bar"><i style="width:60%"></i></div></div>
            <div class="card m"><div class="top"><span class="badge">@include('site.partials.icon', ['name' => 'vitamins', 'size' => 22])</span><span class="src-tag">From your meals</span></div><b style="font-size:18px">Vitamins &amp; minerals</b>
                <div class="vit">@foreach ([['Iron', '11 mg'], ['Calcium', '640 mg'], ['Vitamin B12', '1.8 µg']] as [$n, $v])<div><span>{{ $n }}</span><span class="bar"><i style="width:{{ [56, 64, 45][$loop->index] }}%"></i></span><span>{{ $v }}</span></div>@endforeach</div></div>
        </div>
        <div class="dash-note"><span class="demo-tag">Demo data</span><span>Amounts only: {{ config('app.name') }} shows no ranges, flags or advice for your readings. It's a wellness tracker, not a medical device.</span></div>
    </div>
</section>

{{-- ================= Privacy ================= --}}
<section class="block" id="privacy" style="padding-top:40px">
    <div class="wrap">
        <div class="head">
            <span class="kicker">Privacy</span>
            <h2>Your health data stays yours.</h2>
        </div>
        <div class="trust">
            <div class="card"><span class="badge">@include('site.partials.icon', ['name' => 'lock', 'size' => 22])</span><h3>Audio never stored</h3><p>Your clip becomes text and is deleted, on your phone and on our server.</p></div>
            <div class="card"><span class="badge">@include('site.partials.icon', ['name' => 'shield', 'size' => 22])</span><h3>Read-only health access</h3><p>We read Apple Health or Health Connect. We never write to it.</p></div>
            <div class="card"><span class="badge">@include('site.partials.icon', ['name' => 'report-scan', 'size' => 22])</span><h3>Consent for labs and vitals</h3><p>Each needs its own yes. Turn it off and they're erased.</p></div>
            <div class="card"><span class="badge">@include('site.partials.icon', ['name' => 'check', 'size' => 22])</span><h3>Never sold, never ads</h3><p>Export or delete everything from the app, any time. <a href="{{ route('privacy') }}">Privacy Policy</a></p></div>
        </div>
    </div>
</section>

{{-- ================= App / CTA ================= --}}
<section class="block" id="download" style="padding-top:24px">
    <div class="wrap">
        <div class="cta">
            <div>
                <h2>Coming soon to iPhone and Android.</h2>
                <p>{{ config('app.name') }} is in private testing. Join the waitlist and we'll email you on launch day. Nothing else.</p>
                @include('site.partials.waitlist-form', ['source' => 'cta', 'onDark' => true])
            </div>
            <div class="stores" aria-label="App availability">
                <div class="store">@include('site.partials.mark', ['size' => 40, 'dark' => true])<div><b>iPhone</b><small>App Store</small></div><span class="soon">Coming soon</span></div>
                <div class="store">@include('site.partials.mark', ['size' => 40, 'dark' => true])<div><b>Android</b><small>Google Play</small></div><span class="soon">Coming soon</span></div>
            </div>
        </div>
    </div>
</section>

{{-- ================= FAQ ================= --}}
<section class="block" id="faq" style="padding-top:24px">
    <div class="wrap">
        <div class="head center"><span class="kicker">FAQ</span><h2>Good questions.</h2></div>
        <div class="faq">
            <details open><summary>Does it understand Indian food?</summary><p>Yes. The food database starts with Indian staples like roti, dal, idli, poha and chai, and you can speak in English, Hindi or Hinglish. If we don't know a food yet, we flag it instead of guessing, and you can add its calories yourself.</p></details>
            <details><summary>Does it work with my watch?</summary><p>Yes, if your watch syncs to Apple Health (iPhone) or Health Connect (Android). That covers Apple Watch, Garmin, Samsung, Fitbit, Amazfit, Noise and most others. {{ config('app.name') }} only reads that data; it never writes to it.</p></details>
            <details><summary>Is my voice recorded?</summary><p>Your clip is turned into text and deleted straight away, on your phone and on our server. Only the text of your log is kept. Details are in our <a href="{{ route('privacy') }}">Privacy Policy</a>.</p></details>
            <details><summary>What happens with my lab reports?</summary><p>Reports are read on your phone and the file is never uploaded. You check each value, and only what you save is stored, after you give separate consent. We show your values next to the report's own range, with no advice.</p></details>
            <details><summary>Is this medical advice?</summary><p>No. {{ config('app.name') }} is a tracking and habit tool, not a medical device. Talk to a professional before changing your diet, exercise or medication.</p></details>
            <details><summary>When can I get it?</summary><p>{{ config('app.name') }} is in private testing now and is coming to iPhone and Android soon. <a href="#join">Join the waitlist</a> and we'll email you on launch day.</p></details>
        </div>
    </div>
</section>
@endsection

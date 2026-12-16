@extends('site.layout')

@section('title', config('app.name').' · Just say it. We\'ll log it.')
@section('description', 'Log meals, workouts, water and sleep in one sentence, in English, Hindi or Hinglish. Calories from a real food database, steps and sleep from your watch.')

@section('styles')
    /* ---------- Hero ---------- */
    .hero { position: relative; padding: 72px 0 96px; isolation: isolate; }
    .hero::before { content: ""; position: absolute; inset: -120px 0 0; z-index: -1;
        background:
            radial-gradient(600px 420px at 78% 30%, rgba(34,197,139,.28), transparent 70%),
            radial-gradient(520px 380px at 95% 80%, rgba(255,138,61,.18), transparent 70%),
            radial-gradient(700px 500px at 5% 0%, rgba(59,130,246,.10), transparent 70%); }
    .hero::after { content: ""; position: absolute; inset: -120px 0 0; z-index: -1; opacity: .5;
        background-image: linear-gradient(var(--line) 1px, transparent 1px), linear-gradient(90deg, var(--line) 1px, transparent 1px);
        background-size: 56px 56px; mask-image: radial-gradient(ellipse at 60% 30%, #000 10%, transparent 65%); -webkit-mask-image: radial-gradient(ellipse at 60% 30%, #000 10%, transparent 65%); }
    .hero .wrap { display: grid; grid-template-columns: 1.05fr .95fr; gap: 48px; align-items: center; }
    .hero h1 { margin: 22px 0 20px; }
    .hero .lead { margin: 0 0 32px; }
    .hero-note { margin-top: 18px; font-size: 14px; color: var(--muted); display: flex; gap: 18px; flex-wrap: wrap; }
    .hero-note span { display: inline-flex; align-items: center; gap: 6px; }
    .hero-note svg { color: var(--primary); }
    @media (max-width: 920px) { .hero .wrap { grid-template-columns: 1fr; } .hero { padding: 40px 0 72px; } .stage { margin-top: 12px; } }

    /* ---------- Phone ---------- */
    .stage { position: relative; display: grid; place-items: center; min-height: 640px; }
    .phone { position: relative; width: 300px; height: 620px; border-radius: 52px; padding: 11px; background: linear-gradient(145deg, #2a3430, #0b0f0d 40%, #1c2420); box-shadow: var(--shadow-lg), inset 0 0 0 2px rgba(255,255,255,.08); }
    .phone::before { content: ""; position: absolute; top: 22px; left: 50%; transform: translateX(-50%); width: 92px; height: 26px; border-radius: 20px; background: #000; z-index: 3; }
    .screen { position: relative; height: 100%; border-radius: 42px; overflow: hidden; background: #F5F8F6; color: #0B1B14; font-size: 13px; }
    .sbar { display: flex; justify-content: space-between; padding: 16px 26px 0; font-size: 12px; font-weight: 700; }
    .app-head { padding: 26px 20px 8px; }
    .app-head small { color: #5B6B64; font-weight: 600; }
    .app-head b { display: block; font-size: 22px; letter-spacing: -.03em; }

    /* listening card */
    .listen { margin: 8px 14px; background: #fff; border-radius: 22px; padding: 16px; box-shadow: 0 6px 20px rgba(11,27,20,.06); }
    .listen-top { display: flex; align-items: center; gap: 10px; color: #0E9F6E; font-weight: 700; font-size: 12px; }
    .wave { display: flex; align-items: center; gap: 3px; height: 26px; margin-left: auto; }
    .wave i { width: 3px; border-radius: 3px; background: #0E9F6E; height: 6px; animation: wave 1.1s ease-in-out infinite; }
    .wave i:nth-child(2n) { animation-delay: -.3s; } .wave i:nth-child(3n) { animation-delay: -.6s; } .wave i:nth-child(5n) { animation-delay: -.15s; }
    @keyframes wave { 50% { height: 24px; } }
    .said { margin-top: 10px; font-size: 15px; line-height: 1.45; font-weight: 600; letter-spacing: -.01em; min-height: 88px; }
    .said span { opacity: 0; animation: word 10s infinite both; }
    @keyframes word { 0%, 4% { opacity: 0; } 8%, 92% { opacity: 1; } 100% { opacity: 0; } }

    /* parsed card */
    .parsed { margin: 10px 14px; background: #fff; border-radius: 22px; padding: 6px 14px 14px; box-shadow: 0 6px 20px rgba(11,27,20,.06); animation: rise 10s infinite both; animation-delay: 0s; }
    @keyframes rise { 0%, 38% { opacity: 0; transform: translateY(24px); } 44%, 92% { opacity: 1; transform: none; } 100% { opacity: 0; } }
    .entry { display: flex; align-items: center; gap: 10px; padding: 10px 0; border-bottom: 1px solid #EEF2F0; }
    .entry:last-of-type { border-bottom: 0; }
    .entry .dot { width: 30px; height: 30px; border-radius: 10px; display: grid; place-items: center; font-size: 15px; flex: none; }
    .entry b { display: block; font-size: 13px; } .entry small { color: #5B6B64; font-size: 11px; }
    .entry em { margin-left: auto; font-style: normal; font-weight: 700; font-size: 12px; }
    .confirm { margin-top: 8px; background: linear-gradient(135deg, #22C58B, #0A7F58); color: #fff; text-align: center; border-radius: 14px; padding: 11px; font-weight: 700; }
    .mic { position: absolute; left: 50%; bottom: 26px; transform: translateX(-50%); width: 62px; height: 62px; border-radius: 50%; background: linear-gradient(135deg, #22C58B, #0A7F58); display: grid; place-items: center; box-shadow: 0 10px 30px -6px rgba(14,159,110,.8); }
    .mic { animation: micfade 10s infinite both; }
    @keyframes micfade { 0%, 36% { opacity: 1; transform: translateX(-50%) scale(1); } 42%, 94% { opacity: 0; transform: translateX(-50%) scale(.6); } 100% { opacity: 1; } }
    .mic::before, .mic::after { content: ""; position: absolute; inset: 0; border-radius: 50%; border: 2px solid rgba(34,197,139,.6); animation: ring 2s infinite; }
    .mic::after { animation-delay: 1s; }
    @keyframes ring { from { transform: scale(1); opacity: 1; } to { transform: scale(1.8); opacity: 0; } }

    /* floating chips */
    .chip { position: absolute; display: flex; align-items: center; gap: 10px; padding: 10px 14px 10px 10px; border-radius: 18px; background: var(--glass); backdrop-filter: blur(14px); -webkit-backdrop-filter: blur(14px); border: 1px solid var(--line); box-shadow: var(--shadow); font-size: 13px; line-height: 1.25; animation: float 6s ease-in-out infinite; z-index: 4; }
    .chip .bubble { width: 36px; height: 36px; border-radius: 12px; display: grid; place-items: center; font-size: 18px; }
    .chip b { display: block; font-size: 15px; letter-spacing: -.02em; } .chip small { color: var(--muted); }
    .device { position: relative; }
    .chip.c1 { top: 150px; left: -170px; } .chip.c2 { top: 36px; right: -160px; animation-delay: -2s; } .chip.c3 { bottom: 120px; left: -130px; animation-delay: -4s; }
    @keyframes float { 50% { transform: translateY(-10px); } }
    @media (max-width: 1100px) { .chip.c1 { left: -90px; } .chip.c2 { right: -90px; } .chip.c3 { left: -80px; } }
    @media (max-width: 560px) { .chip { display: none; } .stage { min-height: 0; } }

    /* ---------- Strip ---------- */
    .strip { border-block: 1px solid var(--line); background: var(--surface); }
    .strip .wrap { display: flex; justify-content: space-between; gap: 24px; padding-block: 22px; flex-wrap: wrap; }
    .strip div { display: flex; align-items: center; gap: 10px; font-weight: 700; font-size: 15px; }
    .strip svg { color: var(--primary); }

    /* ---------- Sections ---------- */
    section.block { padding: 110px 0; }
    .head { max-width: 720px; margin-bottom: 52px; }
    .head .lead { margin-top: 16px; }
    .kicker { display: inline-block; font-size: 13px; font-weight: 800; letter-spacing: .12em; text-transform: uppercase; color: var(--primary); margin-bottom: 14px; }

    /* Bento */
    .bento { display: grid; grid-template-columns: repeat(6, 1fr); gap: 18px; }
    .tile { position: relative; overflow: hidden; background: var(--surface); border: 1px solid var(--line); border-radius: var(--radius); padding: 28px; box-shadow: var(--shadow); display: flex; flex-direction: column; gap: 10px; }
    .tile p { margin: 0; color: var(--muted); }
    .tile .viz { margin-top: auto; padding-top: 18px; }
    .t-sentence { grid-column: span 4; } .t-kcal { grid-column: span 2; } .t-sync { grid-column: span 2; } .t-remind { grid-column: span 2; } .t-private { grid-column: span 2; }
    @media (max-width: 980px) { .bento { grid-template-columns: repeat(2, 1fr); } .t-sentence { grid-column: span 2; } .tile { grid-column: span 1; } }
    @media (max-width: 620px) { .bento { grid-template-columns: 1fr; } .t-sentence, .tile { grid-column: span 1; } }

    .sentence { font-size: clamp(19px, 2.4vw, 26px); font-weight: 700; letter-spacing: -.02em; line-height: 1.6; color: var(--text); }
    .hl { padding: 2px 8px; border-radius: 10px; white-space: nowrap; }
    .hl.m { background: rgba(255,138,61,.16); box-shadow: inset 0 -3px 0 rgba(255,138,61,.7); }
    .hl.e { background: rgba(59,130,246,.14); box-shadow: inset 0 -3px 0 rgba(59,130,246,.7); }
    .hl.w { background: rgba(14,165,233,.14); box-shadow: inset 0 -3px 0 rgba(14,165,233,.7); }
    .hl.s { background: rgba(139,92,246,.14); box-shadow: inset 0 -3px 0 rgba(139,92,246,.7); }
    .tags { display: flex; flex-wrap: wrap; gap: 10px; }
    .tag { display: inline-flex; align-items: center; gap: 8px; padding: 8px 14px; border-radius: 999px; font-weight: 700; font-size: 14px; background: var(--surface-2); border: 1px solid var(--line); }
    .tag i { width: 8px; height: 8px; border-radius: 50%; }

    .foods { display: grid; gap: 8px; }
    .food { display: flex; justify-content: space-between; align-items: center; padding: 10px 14px; border-radius: 14px; background: var(--surface-2); font-size: 14px; font-weight: 600; }
    .food span:last-child { color: var(--muted); font-weight: 700; }
    .food.unknown { border: 1px dashed rgba(245,158,11,.7); background: rgba(245,158,11,.08); }
    .food.unknown span:last-child { color: #B45309; font-size: 12px; text-transform: uppercase; letter-spacing: .06em; }
    @media (prefers-color-scheme: dark) { .food.unknown span:last-child { color: #FBBF24; } }

    .rings { display: flex; align-items: center; gap: 18px; }
    .ring { position: relative; width: 108px; height: 108px; flex: none; }
    .ring svg { transform: rotate(-90deg); }
    .ring .v { position: absolute; inset: 0; display: grid; place-items: center; text-align: center; font-weight: 800; font-size: 18px; letter-spacing: -.03em; line-height: 1.1; }
    .ring .v small { display: block; font-size: 11px; font-weight: 600; color: var(--muted); letter-spacing: 0; }
    .ring-bar { flex: 1; display: grid; gap: 10px; font-size: 13px; font-weight: 600; }
    .bar { height: 8px; border-radius: 8px; background: var(--surface-2); overflow: hidden; }
    .bar i { display: block; height: 100%; border-radius: 8px; }

    .notifs { display: grid; gap: 10px; }
    .notif { display: flex; gap: 12px; align-items: flex-start; padding: 12px 14px; border-radius: 18px; background: var(--surface-2); border: 1px solid var(--line); font-size: 13px; line-height: 1.35; }
    .notif:nth-child(2) { transform: scale(.96); opacity: .8; } .notif:nth-child(3) { transform: scale(.92); opacity: .55; }
    .notif .app { width: 30px; height: 30px; border-radius: 8px; flex: none; background: linear-gradient(135deg, #22C58B, #0A7F58); display: grid; place-items: center; }
    .notif b { display: block; } .notif small { color: var(--muted); }
    .notif time { margin-left: auto; color: var(--muted); font-size: 11px; white-space: nowrap; }

    .shield { width: 64px; height: 64px; border-radius: 20px; display: grid; place-items: center; background: var(--tint); color: var(--primary); }
    .checks { list-style: none; margin: 0; padding: 0; display: grid; gap: 10px; font-weight: 600; font-size: 14px; }
    .checks li { display: flex; gap: 10px; align-items: center; }
    .checks li::before { content: ""; width: 20px; height: 20px; border-radius: 50%; flex: none; background: var(--tint) url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 24 24' fill='none' stroke='%230E9F6E' stroke-width='3' stroke-linecap='round' stroke-linejoin='round'%3E%3Cpath d='M6 12l4 4 8-8'/%3E%3C/svg%3E") center/12px no-repeat; }

    /* How it works */
    .how { background: var(--surface); border-block: 1px solid var(--line); }
    .steps { display: grid; grid-template-columns: repeat(3, 1fr); gap: 22px; counter-reset: s; }
    .step { position: relative; padding: 30px; border-radius: var(--radius); background: var(--bg); border: 1px solid var(--line); }
    .step::before { counter-increment: s; content: "0" counter(s); display: block; font-size: 14px; font-weight: 800; color: var(--primary); letter-spacing: .1em; margin-bottom: 18px; }
    .step p { color: var(--muted); margin: 8px 0 0; }
    .step .mini { margin-top: 22px; padding: 16px; border-radius: 18px; background: var(--surface); border: 1px solid var(--line); font-size: 14px; font-weight: 600; min-height: 96px; }
    .step .mini .q { color: var(--muted); font-weight: 500; font-style: italic; }
    @media (max-width: 860px) { .steps { grid-template-columns: 1fr; } }

    /* Marquee */
    .marquee { overflow: hidden; padding: 6px 0; mask-image: linear-gradient(90deg, transparent, #000 10%, #000 90%, transparent); -webkit-mask-image: linear-gradient(90deg, transparent, #000 10%, #000 90%, transparent); }
    .track { display: flex; gap: 14px; width: max-content; animation: scroll 40s linear infinite; }
    .track.rev { animation-direction: reverse; margin-top: 14px; }
    @keyframes scroll { to { transform: translateX(-50%); } }
    .say { padding: 14px 20px; border-radius: 999px; background: var(--surface); border: 1px solid var(--line); box-shadow: var(--shadow); font-weight: 600; white-space: nowrap; }
    .say::before { content: "“"; color: var(--primary); font-weight: 800; margin-right: 2px; }
    .say::after { content: "”"; color: var(--primary); font-weight: 800; margin-left: 2px; }

    /* Today showcase */
    .showcase .wrap { display: grid; grid-template-columns: .9fr 1.1fr; gap: 64px; align-items: center; }
    .showcase ul { list-style: none; padding: 0; margin: 28px 0 0; display: grid; gap: 18px; }
    .showcase li { display: flex; gap: 14px; }
    .showcase li .i { width: 44px; height: 44px; flex: none; border-radius: 14px; display: grid; place-items: center; font-size: 20px; background: var(--surface); border: 1px solid var(--line); }
    .showcase li b { display: block; font-size: 17px; } .showcase li span { color: var(--muted); }
    @media (max-width: 920px) { .showcase .wrap { grid-template-columns: 1fr; } .showcase .stage { order: 2; } }
    .today-rings { display: grid; grid-template-columns: repeat(3, 1fr); gap: 6px; padding: 6px 14px; }
    .tr { background: #fff; border-radius: 18px; padding: 10px 6px; text-align: center; box-shadow: 0 6px 20px rgba(11,27,20,.05); }
    .tr svg { margin: 0 auto; transform: rotate(-90deg); }
    .tr b { display: block; font-size: 13px; margin-top: 4px; } .tr small { color: #5B6B64; font-size: 10px; }
    .card-s { margin: 8px 14px; background: #fff; border-radius: 18px; padding: 12px 14px; box-shadow: 0 6px 20px rgba(11,27,20,.05); }
    .card-s h4 { margin: 0 0 6px; font-size: 11px; color: #5B6B64; text-transform: uppercase; letter-spacing: .08em; }
    .row-s { display: flex; justify-content: space-between; padding: 5px 0; font-weight: 600; font-size: 12.5px; }
    .row-s span:last-child { color: #5B6B64; white-space: nowrap; }
    .synced { font-size: 10px; font-weight: 700; color: #0E9F6E; background: #E7F6F0; border-radius: 6px; padding: 1px 6px; margin-left: 6px; }

    /* FAQ */
    .faq { max-width: 820px; margin: 0 auto; }
    .faq details { border-bottom: 1px solid var(--line); padding: 22px 0; }
    .faq summary { list-style: none; cursor: pointer; font-weight: 700; font-size: 19px; display: flex; justify-content: space-between; gap: 20px; letter-spacing: -.01em; }
    .faq summary::-webkit-details-marker { display: none; }
    .faq summary::after { content: "+"; font-size: 26px; line-height: 1; color: var(--primary); transition: transform .2s; }
    .faq details[open] summary::after { transform: rotate(45deg); }
    .faq p { color: var(--muted); margin: 12px 0 0; max-width: 680px; }

    /* CTA */
    .cta { position: relative; overflow: hidden; border-radius: 36px; padding: 72px 56px; color: #fff; background: radial-gradient(600px 300px at 85% 10%, rgba(255,138,61,.35), transparent 60%), linear-gradient(135deg, #22C58B, #0A7F58 70%); box-shadow: var(--shadow-lg); }
    .cta h2 { color: #fff; max-width: 620px; }
    .cta p { color: rgba(255,255,255,.85); font-size: 19px; max-width: 520px; margin: 16px 0 32px; }
    .cta .waitlist { position: relative; z-index: 1; }
    .cta .watermark { position: absolute; right: -40px; bottom: -80px; opacity: .14; }
    @media (max-width: 620px) { .cta { padding: 48px 26px; border-radius: 28px; } .cta .watermark { right: -90px; } }
@endsection

@section('content')
{{-- ================= Hero ================= --}}
<section class="hero">
    <div class="wrap">
        <div>
            <span class="eyebrow"><span class="live"></span>Speak English, हिंदी or Hinglish</span>
            <h1>Just say it.<br><span class="grad">We'll log it.</span></h1>
            <p class="lead">Meals, workouts, water and sleep, in one sentence. {{ config('app.name') }} turns your voice into a clean daily log, with calories from a real food database and steps and sleep from your watch.</p>
            @include('site.partials.waitlist-form', ['source' => 'hero'])
            <div class="hero-note">
                <span>@include('site.partials.icon', ['name' => 'lock', 'size' => 16]) Audio never stored</span>
                <span>@include('site.partials.icon', ['name' => 'heart', 'size' => 16]) Works with Apple Health &amp; Health Connect</span>
            </div>
        </div>

        <div class="stage" aria-label="{{ config('app.name') }} logging a spoken sentence">
          <div class="device">
            <div class="phone">
                <div class="screen">
                    <div class="sbar"><span>9:41</span><span>●●●</span></div>
                    <div class="app-head"><small>Tuesday</small><b>Log</b></div>
                    <div class="listen">
                        <div class="listen-top">● Listening
                            <div class="wave" aria-hidden="true">@for ($i = 0; $i < 18; $i++)<i></i>@endfor</div>
                        </div>
                        <div class="said">
                            @foreach (explode(' ', '2 roti, dal aur curd for lunch, then a 30 minute walk. 2 glass paani bhi.') as $i => $word)
                                <span style="animation-delay: {{ number_format($i * 0.18, 2) }}s">{{ $word }}</span>
                            @endforeach
                        </div>
                    </div>
                    <div class="parsed">
                        <div class="entry"><span class="dot" style="background:#FFEBDD">🍛</span><div><b>Lunch</b><small>2 roti · dal · curd</small></div><em>490 kcal</em></div>
                        <div class="entry"><span class="dot" style="background:#E3EDFF">🚶</span><div><b>Walk</b><small>Exercise</small></div><em>30 min</em></div>
                        <div class="entry"><span class="dot" style="background:#DFF4FB">💧</span><div><b>Water</b><small>2 glasses</small></div><em>+500 ml</em></div>
                        <div class="confirm">Confirm</div>
                    </div>
                    <div class="mic" aria-hidden="true"><svg width="26" height="26" viewBox="0 0 24 24" fill="none" stroke="#fff" stroke-width="2" stroke-linecap="round"><rect x="9" y="3" width="6" height="11" rx="3"/><path d="M5 11a7 7 0 0 0 14 0M12 18v3"/></svg></div>
                </div>
            </div>
            <div class="chip c1"><span class="bubble" style="background:#FFEBDD">🔥</span><div><b>490 kcal</b><small>from the food database</small></div></div>
            <div class="chip c2"><span class="bubble" style="background:#E7F6F0">👟</span><div><b>8,240 steps</b><small>synced from your watch</small></div></div>
            <div class="chip c3"><span class="bubble" style="background:#EEE7FE">🌙</span><div><b>7h 20m</b><small>last night's sleep</small></div></div>
          </div>
        </div>
    </div>
</section>

<div class="strip">
    <div class="wrap">
        <div>@include('site.partials.icon', ['name' => 'mic', 'size' => 20]) One sentence, whole day</div>
        <div>@include('site.partials.icon', ['name' => 'heart', 'size' => 20]) Apple Health · Health Connect</div>
        <div>@include('site.partials.icon', ['name' => 'doc', 'size' => 20]) Indian food database</div>
        <div>@include('site.partials.icon', ['name' => 'shield', 'size' => 20]) Never sold, never used for ads</div>
    </div>
</div>

{{-- ================= Features ================= --}}
<section class="block" id="features">
    <div class="wrap">
        <div class="head">
            <span class="kicker">Features</span>
            <h2>Tracking that keeps up with your day.</h2>
            <p class="lead">Most people quit tracking within two weeks because logging is a chore. {{ config('app.name') }} cuts it to one sentence.</p>
        </div>
        <div class="bento">
            <article class="tile t-sentence">
                <h3>One sentence. Everything logged.</h3>
                <p>Mix meals, exercise, water and sleep in a single breath. We split it up, and you check before it's saved.</p>
                <div class="viz">
                    <p class="sentence">“Had <span class="hl m">2 rotis with dal</span> for lunch, <span class="hl e">walked 30 min</span>, drank <span class="hl w">2 glasses of water</span> and <span class="hl s">slept 7 hours</span>.”</p>
                    <div class="tags" style="margin-top:18px">
                        <span class="tag"><i style="background:var(--accent)"></i>Meal</span>
                        <span class="tag"><i style="background:var(--sky)"></i>Exercise</span>
                        <span class="tag"><i style="background:#0EA5E9"></i>Water</span>
                        <span class="tag"><i style="background:var(--violet)"></i>Sleep</span>
                    </div>
                </div>
            </article>
            <article class="tile t-kcal">
                <h3>Calories you can trust</h3>
                <p>Numbers come from a food database built for Indian meals. Unknown foods are flagged, never guessed.</p>
                <div class="viz foods">
                    <div class="food"><span>Roti × 2</span><span>240 kcal</span></div>
                    <div class="food"><span>Dal · 1 bowl</span><span>150 kcal</span></div>
                    <div class="food"><span>Curd · 1 bowl</span><span>100 kcal</span></div>
                    <div class="food unknown"><span>Nani's special halwa</span><span>Not guessed</span></div>
                </div>
            </article>
            <article class="tile t-sync">
                <h3>Your watch, already connected</h3>
                <p>Steps, distance, heart rate, sleep, workouts and smart-scale weight from Apple Health or Health Connect. Apple Watch, Garmin, Samsung, Fitbit and more.</p>
                <div class="viz rings">
                    <div class="ring">
                        <svg width="108" height="108" viewBox="0 0 108 108"><circle cx="54" cy="54" r="46" fill="none" stroke="var(--surface-2)" stroke-width="12"/><circle cx="54" cy="54" r="46" fill="none" stroke="url(#rg)" stroke-width="12" stroke-linecap="round" stroke-dasharray="289" stroke-dashoffset="52"/><defs><linearGradient id="rg"><stop offset="0" stop-color="#22C58B"/><stop offset="1" stop-color="#0A7F58"/></linearGradient></defs></svg>
                        <div class="v"><div>8,240<small>of 10,000</small></div></div>
                    </div>
                    <div class="ring-bar">
                        <div>Sleep · 7h 20m<div class="bar"><i style="width:88%;background:var(--violet)"></i></div></div>
                        <div>Active · 410 kcal<div class="bar"><i style="width:68%;background:var(--accent)"></i></div></div>
                    </div>
                </div>
            </article>
            <article class="tile t-remind">
                <h3>Reminders on your schedule</h3>
                <p>Set meal, gym, water and sleep times once, or just say it. Your phone fires them, even offline.</p>
                <div class="viz notifs">
                    <div class="notif"><span class="app">@include('site.partials.mark', ['size' => 13, 'white' => true, 'id' => 'n1'])</span><div><b>Lunch time 🍛</b><small>Tap the mic and say what you ate.</small></div><time>now</time></div>
                    <div class="notif"><span class="app">@include('site.partials.mark', ['size' => 13, 'white' => true, 'id' => 'n2'])</span><div><b>Water break 💧</b><small>A glass now keeps you on track.</small></div><time>3:00 PM</time></div>
                    <div class="notif"><span class="app">@include('site.partials.mark', ['size' => 13, 'white' => true, 'id' => 'n3'])</span><div><b>Gym 🏋️</b><small>Leg day. You've got this.</small></div><time>6:30 PM</time></div>
                </div>
            </article>
            <article class="tile t-private">
                <div class="shield">@include('site.partials.icon', ['name' => 'shield', 'size' => 32])</div>
                <h3>Private by design</h3>
                <p>Your health data is yours. We read it, we never write to it, and we never sell it.</p>
                <ul class="viz checks">
                    <li>Voice clips deleted after transcription</li>
                    <li>Read-only health access</li>
                    <li>Never used for ads</li>
                </ul>
            </article>
        </div>
    </div>
</section>

{{-- ================= How it works ================= --}}
<section class="block how" id="how">
    <div class="wrap">
        <div class="head">
            <span class="kicker">How it works</span>
            <h2>Speak. Check. Done.</h2>
        </div>
        <div class="steps">
            <div class="step">
                <h3>Say it, or type it</h3>
                <p>Tap the mic and talk for up to a minute, in whatever mix of languages you use.</p>
                <div class="mini"><span class="q">“Breakfast 2 idli sambar, gym 45 min, 3 glass paani.”</span></div>
            </div>
            <div class="step">
                <h3>Check the card</h3>
                <p>Everything is split into entries with calories. Fix a quantity, change the meal, or remove a line.</p>
                <div class="mini">
                    <div class="row-s"><span>🍽️ Breakfast · 2 idli, sambar</span><span>250 kcal</span></div>
                    <div class="row-s"><span>🏋️ Gym</span><span>45 min</span></div>
                    <div class="row-s"><span>💧 Water</span><span>3 glasses</span></div>
                </div>
            </div>
            <div class="step">
                <h3>See your day</h3>
                <p>Confirm once. Today brings your logs, steps, sleep and next reminder together on one screen.</p>
                <div class="mini" style="display:flex;align-items:center;gap:14px">
                    <span class="shield" style="width:48px;height:48px;border-radius:14px">@include('site.partials.icon', ['name' => 'heart', 'size' => 24])</span>
                    <span>Done in seconds.<br><span style="color:var(--muted);font-weight:500">No searching. No portion pickers.</span></span>
                </div>
            </div>
        </div>
    </div>
</section>

{{-- ================= Languages ================= --}}
<section class="block" style="padding-bottom:80px">
    <div class="wrap">
        <div class="head" style="text-align:center;margin-inline:auto">
            <span class="kicker">Talk like you talk</span>
            <h2>English, हिंदी or Hinglish.</h2>
            <p class="lead" style="margin-inline:auto">No commands to learn. Say it the way you'd tell a friend.</p>
        </div>
    </div>
    @php
        $lines = ['2 roti aur dal for lunch', 'Gym gaya 45 minutes', '3 glass paani piya', 'Slept 7 hours last night', 'Masala chai and 2 biscuits', 'Morning walk, 40 minutes', 'Ek bowl poha for breakfast', 'Remind me to drink water at 3', 'Ran 5k in 32 minutes', 'Dinner was rice, rajma and salad'];
    @endphp
    <div class="marquee" aria-hidden="true">
        <div class="track">@foreach ([...$lines, ...$lines] as $l)<span class="say">{{ $l }}</span>@endforeach</div>
        <div class="track rev">@foreach ([...array_reverse($lines), ...array_reverse($lines)] as $l)<span class="say">{{ $l }}</span>@endforeach</div>
    </div>
</section>

{{-- ================= Today showcase ================= --}}
<section class="block showcase" style="padding-top:40px">
    <div class="wrap">
        <div>
            <span class="kicker">Today</span>
            <h2>Your whole day on one screen.</h2>
            <p class="lead" style="margin-top:16px">What you logged and what your watch tracked, side by side.</p>
            <ul>
                <li><span class="i">👟</span><div><b>Steps against your goal</b><span>Synced when you open the app.</span></div></li>
                <li><span class="i">🔥</span><div><b>Calories in and out</b><span>Eaten from your logs, burned from your watch.</span></div></li>
                <li><span class="i">🌙</span><div><b>Last night's sleep</b><span>From your watch, or just say it.</span></div></li>
                <li><span class="i">⏰</span><div><b>Your next reminder</b><span>So you know what's coming up.</span></div></li>
            </ul>
        </div>
        <div class="stage" style="min-height:660px" aria-label="The {{ config('app.name') }} Today screen">
            <div class="phone">
                <div class="screen">
                    <div class="sbar"><span>9:41</span><span>●●●</span></div>
                    <div class="app-head" style="padding-top:18px"><small>Tuesday, 15 Dec</small><b>Today</b></div>
                    <div class="today-rings">
                        @foreach ([['8,240', 'steps', 82, '#0E9F6E'], ['670', 'kcal eaten', 34, '#FF8A3D'], ['1.5 L', 'water', 60, '#0EA5E9']] as [$v, $l, $p, $c])
                            <div class="tr">
                                <svg width="58" height="58" viewBox="0 0 58 58"><circle cx="29" cy="29" r="24" fill="none" stroke="#EEF2F0" stroke-width="7"/><circle cx="29" cy="29" r="24" fill="none" stroke="{{ $c }}" stroke-width="7" stroke-linecap="round" stroke-dasharray="150.8" stroke-dashoffset="{{ round(150.8 * (1 - $p / 100), 1) }}"/></svg>
                                <b>{{ $v }}</b><small>{{ $l }}</small>
                            </div>
                        @endforeach
                    </div>
                    <div class="card-s"><h4>Last night</h4><div class="row-s"><span>🌙 7h 20m <span class="synced">Synced</span></span><span>until 6:30 AM</span></div></div>
                    <div class="card-s"><h4>Meals</h4>
                        <div class="row-s"><span>Breakfast · poha, chai</span><span>180 kcal</span></div>
                        <div class="row-s"><span>Lunch · 2 roti, dal, curd</span><span>490 kcal</span></div>
                    </div>
                    <div class="card-s"><h4>Exercise</h4>
                        <div class="row-s"><span>🏃 Run <span class="synced">Watch</span></span><span>5.0 km</span></div>
                    </div>
                    <div class="card-s" style="display:flex;justify-content:space-between;align-items:center"><span style="font-weight:700">⏰ Dinner</span><span style="color:#0E9F6E;font-weight:700">8:00 PM</span></div>
                </div>
            </div>
        </div>
    </div>
</section>

{{-- ================= FAQ ================= --}}
<section class="block how" id="faq">
    <div class="wrap">
        <div class="head" style="text-align:center;margin-inline:auto"><span class="kicker">FAQ</span><h2>Good questions.</h2></div>
        <div class="faq">
            <details open><summary>Does it understand Indian food?</summary><p>Yes. The food database starts with Indian staples like roti, dal, idli, poha and chai, and you can speak in English, Hindi or Hinglish. If we don't know a food yet, we flag it instead of guessing.</p></details>
            <details><summary>Does it work with my watch?</summary><p>Yes, if your watch syncs to Apple Health (iPhone) or Health Connect (Android). That covers Apple Watch, Garmin, Samsung, Fitbit, Amazfit, Noise and most others. {{ config('app.name') }} only reads that data; it never writes to it.</p></details>
            <details><summary>Is my voice recorded?</summary><p>Your clip is turned into text and deleted straight away, on your phone and on our server. Only the text of your log is kept. Details are in our <a href="{{ route('privacy') }}">Privacy Policy</a>.</p></details>
            <details><summary>Is this medical advice?</summary><p>No. {{ config('app.name') }} is a tracking and habit tool. Talk to a professional before changing your diet, exercise or medication.</p></details>
            <details><summary>When can I get it?</summary><p>{{ config('app.name') }} is in private testing now and is coming to iPhone and Android soon. <a href="#join">Join the waitlist</a> and we'll email you on launch day.</p></details>
        </div>
    </div>
</section>

{{-- ================= CTA ================= --}}
<section class="block" id="download">
    <div class="wrap">
        <div class="cta">
            <div class="watermark">@include('site.partials.mark', ['size' => 300, 'white' => true, 'id' => 'wm'])</div>
            <h2>Be first on {{ config('app.name') }}.</h2>
            <p>{{ config('app.name') }} is in private testing and coming soon to iPhone and Android. Join the waitlist and we'll email you on launch day.</p>
            @include('site.partials.waitlist-form', ['source' => 'cta', 'onDark' => true])
        </div>
    </div>
</section>
@endsection

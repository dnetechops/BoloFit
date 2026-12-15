@extends('site.layout')

@section('title', config('app.name').' · Log your whole day in one sentence')

@section('styles')
    .hero { display: grid; grid-template-columns: 1.15fr 0.85fr; gap: 40px; align-items: center; padding: 40px 0 64px; }
    .cta { display: flex; gap: 12px; flex-wrap: wrap; margin-top: 26px; }
    .phone { background: var(--surface); border: 1px solid var(--line); border-radius: 28px; padding: 20px; box-shadow: 0 20px 50px rgba(0,0,0,.08); }
    .said { background: var(--tint); border-radius: 14px; padding: 14px 16px; font-style: italic; margin-bottom: 14px; }
    .said small { display: block; font-style: normal; color: var(--muted); font-size: 12px; margin-bottom: 4px; }
    .row { display: flex; justify-content: space-between; padding: 10px 0; border-bottom: 1px solid var(--line); font-size: 15px; }
    .row:last-child { border-bottom: 0; }
    .row span:last-child { color: var(--muted); white-space: nowrap; padding-left: 12px; }
    .icon { width: 42px; height: 42px; border-radius: 12px; background: var(--tint); display: grid; place-items: center; font-size: 22px; margin-bottom: 12px; }
    .band { background: var(--surface); border-top: 1px solid var(--line); border-bottom: 1px solid var(--line); }
    .faq details { background: var(--surface); border: 1px solid var(--line); border-radius: 14px; padding: 16px 20px; margin-bottom: 10px; }
    .faq summary { font-weight: 600; cursor: pointer; }
    .faq p { color: var(--muted); margin: 10px 0 0; }
    @media (max-width: 820px) { .hero { grid-template-columns: 1fr; } }
@endsection

@section('content')
<div class="wrap">
    <section class="hero">
        <div>
            <span class="pill">English · हिंदी · Hinglish</span>
            <h1 style="margin-top:16px">Log your whole day in one sentence.</h1>
            <p class="lead">Tap the mic and say what you ate and did. {{ config('app.name') }} turns it into meals, workouts, water and sleep, with calories from a real food database. No searching, no portion pickers.</p>
            <div class="cta">
                <a class="btn" href="{{ route('intro') }}">See how it works</a>
                <a class="btn ghost" href="#faq">Questions</a>
            </div>
        </div>
        <div class="phone" aria-label="Example log">
            <div class="said"><small>You said</small>“Two rotis, dal and curd for lunch, then a 30-minute walk, aur 2 glass paani”</div>
            <div class="row"><span>🍽️ Lunch: 2 roti, dal, curd</span><span>kcal added</span></div>
            <div class="row"><span>🚶 Walk</span><span>30 min</span></div>
            <div class="row"><span>💧 Water</span><span>2 glasses</span></div>
            <div class="row"><span>✅ Check, edit, confirm</span><span>one tap</span></div>
        </div>
    </section>
</div>

<div class="band">
    <div class="wrap">
        <section>
            <h2>Everything in one place</h2>
            <p class="lead" style="margin-bottom:26px">Most people quit tracking within two weeks because logging is tedious. We cut it to one sentence.</p>
            <div class="grid">
                <div class="card"><div class="icon">🎙️</div><h3>Speak or type</h3><p>Several meals, a workout, water and sleep, all in one sentence. Fix anything on the card before saving.</p></div>
                <div class="card"><div class="icon">🥗</div><h3>Honest calories</h3><p>Numbers come from the food database, Indian dishes included. Unknown foods are flagged, never guessed.</p></div>
                <div class="card"><div class="icon">⌚</div><h3>Your watch just works</h3><p>Steps, active energy, sleep and workouts from Apple Health or Health Connect: Apple Watch, Garmin, Samsung, Fitbit and more.</p></div>
                <div class="card"><div class="icon">⏰</div><h3>Your schedule, your reminders</h3><p>Set meal, gym, water and sleep times once. Reminders fire on your phone, even offline.</p></div>
            </div>
        </section>
    </div>
</div>

<div class="wrap">
    <section id="faq" class="faq">
        <h2>Questions</h2>
        <details><summary>Does it understand Indian food?</summary><p>Yes. The food list starts with Indian staples, and you can speak in English, Hindi or Hinglish.</p></details>
        <details><summary>Does it work with my watch?</summary><p>Yes, if your watch syncs to Apple Health (iPhone) or Health Connect (Android). {{ config('app.name') }} only reads that data; it never writes to it.</p></details>
        <details><summary>Is my voice recorded?</summary><p>Your clip is turned into text and deleted straight away, on your phone and on our server. Only the text log is kept. Details in our <a href="{{ route('privacy') }}">Privacy Policy</a>.</p></details>
        <details><summary>Is this medical advice?</summary><p>No. It's a tracking and habit tool.</p></details>
        <details><summary>When can I get it?</summary><p>{{ config('app.name') }} is in private testing and coming to iOS and Android.</p></details>
    </section>
</div>
@endsection

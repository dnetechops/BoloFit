@extends('site.layout')

@section('title', 'How '.config('app.name').' works')
@section('description', 'Speak, check, confirm. How '.config('app.name').' turns one sentence into your daily health log.')

@section('styles')
    .steps { counter-reset: step; display: grid; gap: 18px; }
    .step { display: grid; grid-template-columns: 56px 1fr; gap: 18px; align-items: start; }
    .step::before { counter-increment: step; content: counter(step); width: 56px; height: 56px; border-radius: 16px; background: var(--primary); color: var(--on-primary); display: grid; place-items: center; font-weight: 700; font-size: 22px; }
    .step p { margin: 0; color: var(--muted); }
    .quote { border-left: 4px solid var(--secondary); padding: 6px 0 6px 16px; font-style: italic; margin: 10px 0 0; color: var(--text); }
    ul.ticks { list-style: none; padding: 0; margin: 0; }
    ul.ticks li { padding: 8px 0 8px 30px; position: relative; color: var(--muted); }
    ul.ticks li::before { content: "✓"; position: absolute; left: 0; color: var(--primary); font-weight: 700; }
@endsection

@section('content')
<div class="wrap">
    <section style="padding-bottom:20px">
        <span class="pill">Intro</span>
        <h1 style="margin-top:16px">How {{ config('app.name') }} works</h1>
        <p class="lead">One sentence in. A clean daily log out. Here's what happens, from the mic tap to your Today screen.</p>
    </section>

    <section style="padding-top:20px">
        <div class="steps">
            <div class="step"><div class="card">
                <h3>Say it, or type it</h3>
                <p>Tap the mic (up to 60 seconds) or type. Mix languages and mix things up.</p>
                <p class="quote">“Breakfast 2 idli sambar, gym 45 min, slept 7 hours, 3 glass paani”</p>
            </div></div>
            <div class="step"><div class="card">
                <h3>Check the card</h3>
                <p>We split your sentence into meals, exercise, water and sleep, and add calories from the food database. Anything we don't know is marked “incomplete”, never made up. Edit quantities, change the meal or remove a line.</p>
            </div></div>
            <div class="step"><div class="card">
                <h3>Confirm once</h3>
                <p>One tap saves it. Calories are recalculated on the server, and times are kept in your own timezone.</p>
            </div></div>
            <div class="step"><div class="card">
                <h3>See your day</h3>
                <p>Today shows steps against your goal, calories eaten and burned, water, last night's sleep, meals by slot, workouts and your next reminder.</p>
            </div></div>
        </div>
    </section>

    <section>
        <div class="grid">
            <div class="card">
                <h3>⌚ Health sync</h3>
                <ul class="ticks">
                    <li>Reads steps, active energy, sleep and workouts</li>
                    <li>Apple Health on iPhone, Health Connect on Android</li>
                    <li>Read-only: we never write to your health data</li>
                    <li>Syncs when you open the app or pull to refresh</li>
                </ul>
            </div>
            <div class="card">
                <h3>⏰ Reminders</h3>
                <ul class="ticks">
                    <li>Meal, gym, water, sleep or your own</li>
                    <li>Pick the days and time, or just say it</li>
                    <li>Fired by your phone, so they work offline</li>
                    <li>Turn any one off with a switch</li>
                </ul>
            </div>
            <div class="card">
                <h3>🔒 Privacy</h3>
                <ul class="ticks">
                    <li>Voice clips are deleted right after they're turned into text</li>
                    <li>You only ever see your own data</li>
                    <li>Calories come from data, not guesses</li>
                    <li>A tracking tool, not medical advice</li>
                </ul>
            </div>
        </div>
    </section>

    <section style="text-align:center">
        <h2>Coming to iOS and Android</h2>
        <p class="lead" style="margin:0 auto 22px">{{ config('app.name') }} is in private testing.</p>
        <a class="btn" href="{{ route('home') }}">Back to home</a>
    </section>
</div>
@endsection

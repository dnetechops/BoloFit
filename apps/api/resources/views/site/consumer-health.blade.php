@extends('site.legal', ['icon' => 'shield'])

@section('title', 'Consumer Health Data Privacy Policy · '.config('app.name'))
@section('description', 'How '.config('app.name').' collects, uses and shares consumer health data, for US residents (including Washington and Nevada).')
@section('heading', 'Consumer Health Data Privacy Policy')

@section('body')
<p>This policy is for residents of US states with consumer health data laws, including Washington (My Health My Data Act) and Nevada (SB 370). It adds to our <a href="{{ route('privacy') }}">Privacy Policy</a>, which covers everything else. "Consumer health data" means personal information that identifies your past, present or future physical health, such as the logs and measurements below.</p>

<h2 id="what">1. Consumer health data we collect</h2>
<ul>
    <li>Meals and calories, exercise, water and sleep you log, and the text of what you said or typed to log them.</li>
    <li>Height, weight, date of birth and sex in your profile, and your weight and waist history.</li>
    <li>Steps, active energy, distance, floors, heart rate, resting heart rate, heart rate variability, weight, body fat, sleep and workouts, if you connect Apple Health or Health Connect.</li>
    <li>Vitals, after giving separate consent: blood pressure, blood glucose, blood oxygen, respiratory rate and body temperature from Apple Health or Health Connect.</li>
    <li>Lab results you add after giving separate consent: the test, value, unit, date, the lab's printed range, the lab name and your notes.</li>
</ul>

<h2 id="sources">2. Where it comes from</h2>
<p>From you (what you type or say in the app) and, only if you allow it, from Apple Health or Health Connect on your phone. We don't buy health data or get it from anyone else.</p>

<h2 id="why">3. Why we collect and use it</h2>
<p>Only to run {{ config('app.name') }} for you: to turn your sentences into log entries, show your day, week and trends, and compare a lab value with the range on your own report. We never use it for advertising, never sell it, and never use it to decide eligibility for insurance, credit, housing or employment. We don't use precise location or geofencing.</p>

<h2 id="consent">4. Consent</h2>
<p>You consent to the collection described here when you create your account and when you allow each feature (microphone, camera, health data). Lab results and vitals each need a separate, explicit consent in the app. We will ask again, separately, before sharing consumer health data for any purpose not described here. We do not sell consumer health data; we would need your signed authorization to do so, and we don't ask for it.</p>

<h2 id="share">5. Who we share it with</h2>
<table>
    <tr><th>Recipient</th><th>What</th><th>Why</th></tr>
    <tr><td>Groq, Inc. (USA)</td><td>Voice clips and the text of your logs (not lab results or vitals)</td><td>Speech-to-text, and turning sentences into entries</td></tr>
    <tr><td>OpenAI, L.L.C. (USA), backup only</td><td>The same, only when Groq is unavailable or at its limit</td><td>The same</td></tr>
    <tr><td><x-legal key="hosting" label="hosting provider" /></td><td>All data stored by the service</td><td>Servers and database</td></tr>
</table>
<p>All of them process data only on our instructions, under contract. We have no affiliates that receive consumer health data. We may disclose data if the law requires it.</p>

<h2 id="rights">6. Your rights</h2>
<ul>
    <li><strong>Confirm and access:</strong> ask whether we hold your consumer health data and get a copy. In the app, Profile → Privacy &amp; data → Export my data gives you everything at once.</li>
    <li><strong>Third parties:</strong> get the list of every third party and affiliate we share it with (section 5) and how to contact them.</li>
    <li><strong>Withdraw consent:</strong> turn off health access in your phone's settings, or turn off lab results or vitals in the app (which erases them).</li>
    <li><strong>Delete:</strong> delete your account in the app, which deletes all your data straight away, or ask us by email. We also tell our processors to delete it.</li>
    <li><strong>Appeal:</strong> if we decline a request, email us with "Appeal" in the subject. We answer within 45 days. If you're still not satisfied, you can contact your state attorney general (in Washington, the Washington State Attorney General's Office).</li>
</ul>
<p>Email <x-legal key="email" label="privacy contact email" /> from your account email to make a request. We reply within 45 days and don't charge for it. We won't treat you differently for using these rights.</p>

<h2 id="contact">7. Contact</h2>
<p>{{ config('legal.company') }} (<x-legal key="entity" label="registered legal name" />), <x-legal key="address" label="registered address" />. Email: <x-legal key="email" label="privacy contact email" />.</p>
@endsection

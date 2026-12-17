@extends('site.legal', ['icon' => 'doc'])

@section('title', 'Terms of Use · '.config('app.name'))
@section('description', 'The terms for using '.config('app.name').', a health tracking and habit tool by '.config('legal.company').'.')
@section('heading', 'Terms of Use')

@section('body')
<p>These terms are an agreement between you and {{ config('legal.company') }} (<x-legal key="entity" label="registered legal name" />) for using {{ config('app.name') }}, both the app and this website. By creating an account or using {{ config('app.name') }}, you agree to them and to our <a href="{{ route('privacy') }}">Privacy Policy</a>.</p>

<nav class="toc" aria-label="Contents"><strong>Contents</strong>
    <ol>
        <li><a href="#not-medical">Not medical advice</a></li>
        <li><a href="#eligibility">Who can use it</a></li>
        <li><a href="#account">Your account</a></li>
        <li><a href="#service">What the service does</a></li>
        <li><a href="#acceptable">Acceptable use</a></li>
        <li><a href="#content">Your data and content</a></li>
        <li><a href="#third">Third-party services</a></li>
        <li><a href="#beta">Testing, changes and fees</a></li>
        <li><a href="#ip">Our rights</a></li>
        <li><a href="#ending">Ending your use</a></li>
        <li><a href="#disclaimer">Disclaimers</a></li>
        <li><a href="#liability">Limitation of liability</a></li>
        <li><a href="#law">Governing law</a></li>
        <li><a href="#changes">Changes and contact</a></li>
    </ol>
</nav>

<h2 id="not-medical">1. Not medical advice</h2>
<p>{{ config('app.name') }} is a tracking and habit tool. It is <strong>not</strong> a medical device, and it does not diagnose, treat or prevent any condition. Calories, sleep and activity figures are estimates. If you add lab results, {{ config('app.name') }} only shows them next to the range printed on your report and how they change over time; it does not interpret them, and "below" or "above" that range is not a diagnosis. Talk to a qualified professional before changing your diet, exercise or medication. In an emergency, call your local emergency number.</p>

<h2 id="eligibility">2. Who can use it</h2>
<p>You must be at least 18, and able to form a binding contract where you live.</p>

<h2 id="account">3. Your account</h2>
<p>Give accurate information, keep your password private, and tell us if you think someone else has accessed your account. You are responsible for activity on your account. One account per person.</p>

<h2 id="service">4. What the service does</h2>
<ul>
    <li>Turns what you say or type into meals, exercise, water, sleep and reminder entries using AI. It can get things wrong, so check the card before you confirm.</li>
    <li>Calories come from our food database. Foods we don't know are marked incomplete, never guessed, so totals may be incomplete.</li>
    <li>If you allow it, reads activity, heart, body (weight, body fat) and sleep data from Apple Health or Health Connect.</li>
    <li>Keeps your weight history and, only if you turn them on, lab results you type in. You are responsible for entering them correctly; check them against your report.</li>
    <li>Reminders are fired by your phone. Delivery depends on your device's settings, battery saving and notification permissions, and may be late or missed.</li>
</ul>

<h2 id="acceptable">5. Acceptable use</h2>
<p>Don't misuse {{ config('app.name') }}. In particular, don't:</p>
<ul>
    <li>break the law or anyone else's rights;</li>
    <li>access other people's data or accounts, or try to get around security or rate limits;</li>
    <li>reverse engineer, scrape or overload the service, or use it to build a competing product;</li>
    <li>upload malware, or content that is abusive or not yours to share.</li>
</ul>

<h2 id="content">6. Your data and content</h2>
<p>You own your logs and data. You give us permission to store and process them only to run {{ config('app.name') }} for you, as described in the <a href="{{ route('privacy') }}">Privacy Policy</a>. We don't sell your data, and we never use health data for advertising.</p>

<h2 id="third">7. Third-party services</h2>
<p>{{ config('app.name') }} works with services we don't control, such as Apple Health, Health Connect, the App Store, Google Play, and our AI providers (Groq, and OpenAI as a backup). Their own terms apply to your use of them, and we're not responsible for them.</p>

<h2 id="beta">8. Testing, changes and fees</h2>
<p>{{ config('app.name') }} is in private testing. Features may change, break or be removed, and data from testing could be reset after notice. The service is currently free. If we introduce paid features, we'll show the price and terms before you're charged anything.</p>

<h2 id="ip">9. Our rights</h2>
<p>{{ config('app.name') }}, its design, software, food database and brand belong to {{ config('legal.company') }} and its licensors. We give you a personal, non-transferable, revocable licence to use the app for your own non-commercial use.</p>

<h2 id="ending">10. Ending your use</h2>
<p>You can stop using {{ config('app.name') }} and ask us to delete your account at any time (see the Privacy Policy). We may suspend or close accounts that break these terms or put other users or the service at risk. Where reasonable, we'll tell you first.</p>

<h2 id="disclaimer">11. Disclaimers</h2>
<p>To the extent the law allows, {{ config('app.name') }} is provided "as is" and "as available", without warranties of any kind, including accuracy, fitness for a particular purpose or uninterrupted availability. Nothing in these terms limits rights you have under consumer protection laws that can't be waived.</p>

<h2 id="liability">12. Limitation of liability</h2>
<p>To the extent the law allows, {{ config('legal.company') }} is not liable for indirect, incidental or consequential losses, or for decisions you make based on the app's estimates. Our total liability for any claim is limited to the amount you paid us in the 12 months before it (zero while the service is free). We don't exclude liability that the law doesn't allow us to exclude.</p>

<h2 id="law">13. Governing law</h2>
<p>These terms are governed by <x-legal key="governing_law" label="governing law and courts" />. If you live in Canada or India, you also keep the protection of the mandatory laws of your province or state.</p>

<h2 id="changes">14. Changes and contact</h2>
<p>We may update these terms. If a change matters, we'll tell you in the app or by email before it applies, and you can stop using {{ config('app.name') }} if you don't agree. Questions: <x-legal key="email" label="contact email" />.</p>
@endsection

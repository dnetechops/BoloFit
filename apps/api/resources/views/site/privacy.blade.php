@extends('site.legal', ['icon' => 'shield'])

@section('title', 'Privacy Policy · '.config('app.name'))
@section('description', 'What '.config('app.name').' collects, why, who processes it, and your rights under India\'s DPDP Act and Canada\'s PIPEDA.')
@section('heading', 'Privacy Policy')

@section('body')
<p>This policy explains what {{ config('app.name') }} (the app and this website) collects, why, who we share it with, and the choices you have. It is written for users in India (Digital Personal Data Protection Act, 2023) and Canada (PIPEDA). In short: we collect what's needed to run your health log, we never sell it, and we never use your health data for advertising.</p>

<nav class="toc" aria-label="Contents"><strong>Contents</strong>
    <ol>
        <li><a href="#who">Who we are</a></li>
        <li><a href="#collect">What we collect</a></li>
        <li><a href="#voice">Voice and text logging</a></li>
        <li><a href="#health">Apple Health and Health Connect</a></li>
        <li><a href="#use">How we use your data</a></li>
        <li><a href="#share">Who we share it with</a></li>
        <li><a href="#keep">How long we keep it</a></li>
        <li><a href="#security">Security</a></li>
        <li><a href="#rights">Your rights and choices</a></li>
        <li><a href="#children">Children</a></li>
        <li><a href="#changes">Changes</a></li>
        <li><a href="#contact">Contact and grievances</a></li>
    </ol>
</nav>

<h2 id="who">1. Who we are</h2>
<p>{{ config('app.name') }} is made by {{ config('legal.company') }} (<x-legal key="entity" label="registered legal name" />), <x-legal key="address" label="registered address" />. For the DPDP Act we are the Data Fiduciary, and under PIPEDA the organization responsible for your personal information.</p>

<h2 id="collect">2. What we collect</h2>
<table>
    <tr><th>Data</th><th>Examples</th><th>Why</th></tr>
    <tr><td>Account</td><td>Name, email, password (stored only as a secure hash)</td><td>Sign-in and account security</td></tr>
    <tr><td>Profile (optional)</td><td>Height, weight, date of birth, sex, timezone, water and step goals</td><td>Showing your progress against your goals, in your local day</td></tr>
    <tr><td>Your logs</td><td>Meals and calories, exercise, water, sleep, and the text of what you said or typed</td><td>Your health log and Today screen</td></tr>
    <tr><td>Health data you allow</td><td>Steps, active energy, sleep sessions, workouts</td><td>Showing your activity next to your logs (see section 4)</td></tr>
    <tr><td>Reminders</td><td>Reminder type, days and times</td><td>Syncing your schedule; the phone fires the notifications</td></tr>
    <tr><td>Waitlist (website)</td><td>Email, which phone you use, which form you used</td><td>Telling you when {{ config('app.name') }} launches (see below)</td></tr>
    <tr><td>Technical</td><td>IP address, device type, app version, error and request logs</td><td>Security, rate limiting and fixing problems</td></tr>
</table>
<p>We don't use advertising SDKs, and this website sets no cookies.</p>
<p id="waitlist"><strong>Waitlist.</strong> If you join the waitlist on our website, we keep your email and the phone you picked, only to tell you when {{ config('app.name') }} launches. We don't add you to marketing lists and we don't share your email except with the provider we use to send the launch email. We delete waitlist emails once launch emails are sent, and in any case within 12 months, or sooner if you ask (section 9).</p>

<h2 id="voice">3. Voice and text logging</h2>
<ul>
    <li>When you tap the mic, your clip (up to 60 seconds) is uploaded and sent to our speech-to-text provider (section 6) to turn it into text.</li>
    <li><strong>We don't keep audio.</strong> The clip is deleted from your phone after upload, and it is never stored on our servers.</li>
    <li>The text (what you said or typed) is sent to our language-model provider to split it into meals, exercise, water, sleep and reminders. We keep the text with your log so you can see what was recorded.</li>
    <li>Calories come from our food database, not from the AI. Foods we don't know are marked incomplete, never guessed.</li>
</ul>

<h2 id="health">4. Apple Health and Health Connect</h2>
<p>If you connect them, {{ config('app.name') }} <strong>reads</strong> steps, active energy, sleep and workouts from Apple Health (iPhone) or Health Connect (Android). It never writes to them.</p>
<ul>
    <li>We use this data only to show your activity, sleep and calories burned in {{ config('app.name') }}.</li>
    <li>We <strong>never</strong> use it for advertising or marketing, never sell it, and never share it with data brokers or information resellers.</li>
    <li>We never use it to decide eligibility for credit, insurance or employment.</li>
    <li>We share it only with the service providers needed to run {{ config('app.name') }} (section 6), under contract, or when the law requires.</li>
    <li>You can turn access off at any time in iOS Settings → Health, or in Health Connect on Android. Data already synced stays in your log until you delete it (section 9).</li>
</ul>
<p>{{ config('app.name') }}'s use of information received from Health Connect follows the <a href="https://support.google.com/googleplay/android-developer/answer/12991134" rel="noopener">Health Connect Permissions policy</a>, including its Limited Use requirements.</p>

<h2 id="use">5. How we use your data</h2>
<ul>
    <li>To run the service: turn your sentences into log entries, work out calories, show your day, and sync reminders across your devices.</li>
    <li>To keep it safe: sign-in, rate limits and abuse prevention.</li>
    <li>To fix and improve it: error logs and aggregated usage. We don't log what you said at normal log levels.</li>
    <li>To contact you about your account, or about changes to these documents.</li>
</ul>
<p>We process your data based on your consent, which you give when you sign up and when you allow each permission (microphone, notifications, health data). You can withdraw consent at any time (section 9).</p>

<h2 id="share">6. Who we share it with</h2>
<p>We don't sell your personal data. We share it only with service providers that process it for us under contract:</p>
<table>
    <tr><th>Provider</th><th>What they receive</th><th>Purpose</th></tr>
    <tr><td>Groq, Inc. (USA)</td><td>Voice clips and the text of your logs</td><td>Speech-to-text, and turning sentences into structured entries</td></tr>
    <tr><td><x-legal key="hosting" label="hosting provider" /></td><td>All data stored by the service</td><td>Servers and database</td></tr>
</table>
<p>Some providers are outside India or Canada, so your data may be processed in other countries, including the United States, with the protections this policy describes. We may also disclose data if the law requires it, or to protect the rights and safety of our users.</p>

<h2 id="keep">7. How long we keep it</h2>
<ul>
    <li>Audio: not kept (section 3).</li>
    <li>Account, profile, logs and synced health data: for as long as your account is active.</li>
    <li>After you ask us to delete your account, we delete your personal data within 30 days, except what the law requires us to keep.</li>
    <li>Technical logs: kept for a short period for security, then deleted.</li>
</ul>

<h2 id="security">8. Security</h2>
<p>Data travels over encrypted connections (HTTPS). Passwords are stored only as secure hashes, and your sign-in token is kept in your phone's secure storage (Keychain or Keystore). Each account can only reach its own data. No system is perfectly secure; if a breach affects you, we will notify you and the relevant authorities as the law requires.</p>

<h2 id="rights">9. Your rights and choices</h2>
<p>Depending on where you live, you can:</p>
<ul>
    <li>access a summary of your personal data and how it's used;</li>
    <li>correct or update it (most of it you can edit in the app);</li>
    <li>delete your account and data;</li>
    <li>withdraw consent, for example by turning off health access, the microphone or notifications in your phone's settings;</li>
    <li>nominate someone to exercise your rights if you die or become incapacitated (India);</li>
    <li>have a grievance addressed (section 12).</li>
</ul>
<p>To make a request, email <x-legal key="email" label="privacy contact email" /> from your account email. We reply within 30 days. You can also do two of these yourself in the app, under Profile → Privacy &amp; data: <strong>Export my data</strong> gives you a copy of everything you logged, and <strong>Delete account</strong> removes your account and all its data straight away. If you're not satisfied, you can complain to the Data Protection Board of India or the Office of the Privacy Commissioner of Canada.</p>

<h2 id="children">10. Children</h2>
<p>{{ config('app.name') }} is not meant for anyone under 18, and we don't knowingly collect data from children. If you think a child has signed up, contact us and we'll delete the account.</p>

<h2 id="changes">11. Changes</h2>
<p>If we make important changes, we'll tell you in the app or by email before they apply. The date at the top shows when this policy last changed.</p>

<h2 id="contact">12. Contact and grievances</h2>
<p>
    @include('site.partials.icon', ['name' => 'mail', 'size' => 18])
    Email: <x-legal key="email" label="privacy contact email" /><br>
    Grievance Officer (India): <x-legal key="grievance_officer" label="grievance officer name" /><br>
    Address: <x-legal key="address" label="registered address" />
</p>
<p>See also our <a href="{{ route('terms') }}">Terms of Use</a>.</p>
@endsection

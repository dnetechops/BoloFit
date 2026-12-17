@extends('site.legal', ['icon' => 'shield'])

@section('title', 'Privacy Policy · '.config('app.name'))
@section('description', 'What '.config('app.name').' collects, why, who processes it, and your rights in India (DPDP Act), Canada (PIPEDA, Quebec Law 25) and the United States.')
@section('heading', 'Privacy Policy')

@section('body')
<p>This policy explains what {{ config('app.name') }} (the app and this website) collects, why, who we share it with, and the choices you have. It is written for users in India (Digital Personal Data Protection Act, 2023), Canada (PIPEDA and, in Quebec, Law 25) and the United States (including state consumer health data laws such as Washington's My Health My Data Act). US residents: see also our <a href="{{ route('consumer-health') }}">Consumer Health Data Privacy Policy</a>. In short: we collect what's needed to run your health log, we never sell it, and we never use your health data for advertising.</p>

<nav class="toc" aria-label="Contents"><strong>Contents</strong>
    <ol>
        <li><a href="#who">Who we are</a></li>
        <li><a href="#collect">What we collect</a></li>
        <li><a href="#voice">Voice and text logging</a></li>
        <li><a href="#health">Apple Health and Health Connect</a></li>
        <li><a href="#labs">Lab results, vitals and weight history</a></li>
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
    <tr><td>Health profile (optional)</td><td>Weight and waist over time; lab results you add, such as vitamin D, B12, iron, haemoglobin, blood sugar, cholesterol and thyroid values, with the test date, the lab's range, the lab name and your notes</td><td>Showing how your numbers change over time (see section 5). Lab results need your separate consent</td></tr>
    <tr><td>Vitals (optional)</td><td>Blood pressure, blood glucose, blood oxygen (SpO2), respiratory rate and body temperature, read from Apple Health or Health Connect, with the time of each reading</td><td>Showing your latest readings (see section 5). Vitals need their own separate consent</td></tr>
    <tr><td>Health data you allow</td><td>Steps, active energy, distance, floors, heart rate, resting heart rate, heart rate variability, weight and body fat (from a smart scale), sleep sessions, workouts</td><td>Showing your activity next to your logs (see section 4)</td></tr>
    <tr><td>Reminders</td><td>Reminder type, days and times</td><td>Syncing your schedule; the phone fires the notifications</td></tr>
    <tr><td>Waitlist (website)</td><td>Email, which phone you use, which form you used</td><td>Telling you when {{ config('app.name') }} launches (see below)</td></tr>
    <tr><td>Technical</td><td>IP address, device type, app version, error and request logs</td><td>Security, rate limiting and fixing problems</td></tr>
    <tr><td id="crash">Crash reports</td><td>When the app or our servers hit an error: the type of error, where in our code it happened, the app version, and the phone model and operating system. Never the error's text, what you logged, your health data, the screens you visited, your name, email or any account ID</td><td>Finding and fixing bugs</td></tr>
</table>
<p>We don't use advertising SDKs, and this website sets no cookies.</p>
<p id="waitlist"><strong>Waitlist.</strong> If you join the waitlist on our website, we keep your email and the phone you picked, only to tell you when {{ config('app.name') }} launches. We don't add you to marketing lists and we don't share your email except with the provider we use to send the launch email. We delete waitlist emails once launch emails are sent, and in any case within 12 months, or sooner if you ask (section 10).</p>

<h2 id="voice">3. Voice and text logging</h2>
<ul>
    <li>When you tap the mic, your clip (up to 60 seconds) is uploaded and sent to our speech-to-text provider (section 7) to turn it into text.</li>
    <li><strong>We don't keep audio.</strong> The clip is deleted from your phone after upload, and it is never stored on our servers.</li>
    <li><strong>Offline.</strong> If you log with no network, the clip or text waits in the app's private storage on your phone (other apps can't read it) and is sent when you're back online, then the clip is deleted. Signing out deletes anything still waiting.</li>
    <li>The text (what you said or typed) is sent to our language-model provider to split it into meals, exercise, water, sleep and reminders. We keep the text with your log so you can see what was recorded.</li>
    <li>Calories come from our food database, not from the AI. Foods we don't know are marked incomplete, never guessed. You can add their calories yourself (Profile → My foods): that number is used only for your own logs, and no one else sees it.</li>
</ul>

<h2 id="health">4. Apple Health and Health Connect</h2>
<p>If you connect them, {{ config('app.name') }} <strong>reads</strong> steps, active energy, distance, floors, heart rate, resting heart rate, heart rate variability, weight, body fat, sleep and workouts from Apple Health (iPhone) or Health Connect (Android). It never writes to them. Heart numbers are shown as raw values only, for your information: {{ config('app.name') }} is not a medical device and gives no ranges or advice.</p>
<ul>
    <li>We use this data only to show your activity, sleep and calories burned in {{ config('app.name') }}.</li>
    <li>We <strong>never</strong> use it for advertising or marketing, never sell it, and never share it with data brokers or information resellers.</li>
    <li>We never use it to decide eligibility for credit, insurance or employment.</li>
    <li>We share it only with the service providers needed to run {{ config('app.name') }} (section 7), under contract, or when the law requires.</li>
    <li>Once connected, {{ config('app.name') }} also syncs in the background (about once an hour on Android if you allow "read in the background"; on iPhone when iOS allows), so your Today screen is current when you open it. It reads the same data, nothing more. Signing out stops it.</li>
    <li>You can turn access off at any time in iOS Settings → Health, or in Health Connect on Android. Data already synced stays in your log until you delete it (section 10).</li>
</ul>
<p>{{ config('app.name') }}'s use of information received from Health Connect follows the <a href="https://support.google.com/googleplay/android-developer/answer/12991134" rel="noopener">Health Connect Permissions policy</a>, including its Limited Use requirements.</p>

<h2 id="labs">5. Lab results, vitals and weight history</h2>
<p>You can keep a history of your weight and waist, and add results from blood tests and other lab reports. These are sensitive health data, so we treat them with extra care:</p>
<ul>
    <li><strong>Separate consent.</strong> Lab results are off until you turn them on in the app and tick two boxes: that you agree to this section, and that you are 18 or older. We record when you agreed and to which version of this text.</li>
    <li><strong>You type them in, or scan your report.</strong> Scanning reads a photo or PDF of your report on your phone (Google ML Kit and PDFium, which run on the device). The photo or PDF is never uploaded to us or anyone else and is deleted right after reading; a PDF password is used only to open the file and is never saved; you check every value before it is saved. We store each value as printed on your report. We do not ask your lab or doctor for anything.</li>
    <li><strong>No diagnosis.</strong> {{ config('app.name') }} only compares a value with the range printed on your own report, and shows how it changes over time. It doesn't tell you what a value means for your health (see our <a href="{{ route('terms') }}#not-medical">Terms</a>).</li>
    <li><strong>Who sees them.</strong> Only you. Lab results are not sent to our AI provider, not shown to our staff in our admin tools, never sold, never used for advertising, and never used to decide eligibility for insurance, credit or employment. Your notes are encrypted in our database.</li>
    <li><strong>Turning it off.</strong> In the app, choose Turn off lab results. We stop processing them and erase all of them straight away. We keep only a record that you gave and withdrew consent, as proof, until you delete your account.</li>
    <li id="vitals"><strong>Vitals.</strong> If you turn them on, separately from lab results, with the same two boxes, {{ config('app.name') }} reads blood pressure, blood glucose, blood oxygen, respiratory rate and body temperature from Apple Health or Health Connect (your phone asks for that permission too, only then). Blood oxygen and respiratory rate are kept as one average per day. We show the values as recorded: no ranges, no flags, no advice. The same protections as lab results apply: only you see them, they never go to our AI provider or our admin tools, and choosing Turn off vitals stops reading them and erases them all straight away.</li>
    <li>Weight history works like the rest of your profile: it doesn't need separate consent, and the newest weight is also your profile weight.</li>
</ul>

<h2 id="use">6. How we use your data</h2>
<ul>
    <li>To run the service: turn your sentences into log entries, work out calories, show your day, and sync reminders across your devices.</li>
    <li>To keep it safe: sign-in, rate limits and abuse prevention.</li>
    <li>To fix and improve it: error logs and aggregated usage. We don't log what you said at normal log levels.</li>
    <li>To contact you about your account, or about changes to these documents.</li>
</ul>
<p>We process your data based on your consent, which you give when you sign up and when you allow each permission (microphone, camera and photos, notifications, health data), and separately for lab results and for vitals (section 5). For sensitive health data this is express consent, as PIPEDA, Quebec's Law 25 and US consumer health data laws require. You can withdraw consent at any time (section 10).</p>

<h2 id="share">7. Who we share it with</h2>
<p>We don't sell your personal data. We share it only with service providers that process it for us under contract:</p>
<table>
    <tr><th>Provider</th><th>What they receive</th><th>Purpose</th></tr>
    <tr><td>Groq, Inc. (USA)</td><td>Voice clips and the text of your logs</td><td>Speech-to-text, and turning sentences into structured entries</td></tr>
    <tr><td>OpenAI, L.L.C. (USA), backup only</td><td>The same, only when Groq is unavailable or at its limit</td><td>The same</td></tr>
    <tr><td><x-legal key="hosting" label="hosting provider" /></td><td>All data stored by the service</td><td>Servers and database</td></tr>
    <tr><td>Functional Software, Inc. (Sentry, USA)</td><td>Crash reports only, with no health data or account details (section 2)</td><td>Error monitoring</td></tr>
</table>
<p>Some providers are outside India or Canada, so your data may be processed in other countries, including the United States, with the protections this policy describes. We may also disclose data if the law requires it, or to protect the rights and safety of our users.</p>

<h2 id="keep">8. How long we keep it</h2>
<ul>
    <li>Audio: not kept (section 3).</li>
    <li>Account, profile, logs, weight history and synced health data: for as long as your account is active.</li>
    <li>Lab results: until you delete them, turn lab results off, or delete your account. Each of these erases them straight away.</li>
    <li>Vitals: until you turn vitals off or delete your account, which erases them straight away.</li>
    <li>After you ask us to delete your account, we delete your personal data within 30 days, except what the law requires us to keep.</li>
    <li>Technical logs: kept for a short period for security, then deleted. Crash reports: up to 90 days.</li>
</ul>

<h2 id="security">9. Security</h2>
<p>Data travels over encrypted connections (HTTPS). Passwords are stored only as secure hashes, and your sign-in token is kept in your phone's secure storage (Keychain or Keystore). Each account can only reach its own data. No system is perfectly secure; if a breach affects you, we will notify you and the relevant authorities as the law requires, including the Data Protection Board of India, the Office of the Privacy Commissioner of Canada (and Quebec's Commission d'accès à l'information), and, in the US, the Federal Trade Commission under its Health Breach Notification Rule.</p>

<h2 id="rights">10. Your rights and choices</h2>
<p>Depending on where you live, you can:</p>
<ul>
    <li>access a summary of your personal data and how it's used;</li>
    <li>correct or update it (most of it you can edit in the app);</li>
    <li>delete your account and data;</li>
    <li>withdraw consent, for example by turning off health access, the microphone, the camera, photos or notifications in your phone's settings;</li>
    <li>withdraw consent for lab results or for vitals, which erases them (section 5);</li>
    <li>nominate someone to exercise your rights if you die or become incapacitated (India);</li>
    <li>in the US, where state law gives you these rights: confirm whether we hold your consumer health data, get the list of every third party and affiliate we share it with, and appeal if we refuse a request (see our <a href="{{ route('consumer-health') }}">Consumer Health Data Privacy Policy</a>);</li>
    <li>have a grievance addressed (section 13).</li>
</ul>
<p>To make a request, email <x-legal key="email" label="privacy contact email" /> from your account email. We reply within 30 days. You can also do two of these yourself in the app, under Profile → Privacy &amp; data: <strong>Export my data</strong> gives you a copy of everything you logged, and <strong>Delete account</strong> removes your account and all its data straight away. If you're not satisfied, you can complain to the Data Protection Board of India, the Office of the Privacy Commissioner of Canada (or Quebec's Commission d'accès à l'information), or your US state attorney general.</p>

<h2 id="children">11. Children</h2>
<p>{{ config('app.name') }} is not meant for anyone under 18, and we don't knowingly collect data from children. If you think a child has signed up, contact us and we'll delete the account.</p>

<h2 id="changes">12. Changes</h2>
<p>If we make important changes, we'll tell you in the app or by email before they apply. The date at the top shows when this policy last changed.</p>

<h2 id="contact">13. Contact and grievances</h2>
<p>
    @include('site.partials.icon', ['name' => 'mail', 'size' => 18])
    Email: <x-legal key="email" label="privacy contact email" /><br>
    Grievance Officer (India): <x-legal key="grievance_officer" label="grievance officer name" /><br>
    Person in charge of personal information (Canada / Quebec): <x-legal key="privacy_officer" label="privacy officer name" /><br>
    Address: <x-legal key="address" label="registered address" />
</p>
<p>See also our <a href="{{ route('terms') }}">Terms of Use</a>.</p>
@endsection

@extends('admin.layout')
@section('title', 'Beta metrics')
@php($pct = fn ($v) => $v === null ? '—' : $v.'%')
@section('content')
<h1>Beta metrics</h1>
<p class="sub">The PRFAQ's v1 success metrics. Counts and rates only: no one's logs are shown. Admin accounts are left out.
    Days are UTC, from each person's sign-up time. "Active" = sent a log (voice, typed or a usual-meal chip); health sync doesn't count.</p>

@php($all = collect($retention)->firstWhere('week', 'all'))
<div class="grid">
    @foreach (\App\Services\Admin\BetaMetrics::RETENTION_DAYS as $n)
        <div class="card kpi" id="kpi-d{{ $n }}"><b>{{ $pct($all['days'][$n]['pct']) }}</b>
            <span>day-{{ $n }} retention · {{ $all['days'][$n]['returned'] }} of {{ $all['days'][$n]['eligible'] }}</span></div>
    @endforeach
    <div class="card kpi" id="kpi-voice"><b>{{ $pct($mix['voice_meal_pct']) }}</b><span>of meals logged by voice (30 days)</span></div>
    <div class="card kpi" id="kpi-parse"><b>{{ $pct($parser['failed_pct']) }}</b><span>of parses failed (30 days, target ≤ 10%)</span></div>
    <div class="card kpi" id="kpi-unknown"><b>{{ $pct($foods['unknown_pct']) }}</b><span>of foods with calories unknown (30 days)</span></div>
</div>

<h2>Retention by sign-up week</h2>
<p class="small muted">Day N = came back and logged between N and N+1 days after signing up. "—" until someone in the week reaches day N.
    Small weeks swing a lot: read the people counts, not just the %.</p>
<table id="retention">
    <thead><tr><th>Week of</th><th class="num">Signed up</th>
        @foreach (\App\Services\Admin\BetaMetrics::RETENTION_DAYS as $n)<th class="num">Day {{ $n }}</th>@endforeach</tr></thead>
    <tbody>
    @foreach ($retention as $r)
        <tr @class(['total' => $r['week'] === 'all'])>
            <td>{{ $r['week'] === 'all' ? 'All (12 weeks)' : \Illuminate\Support\Carbon::parse($r['week'])->format('j M Y') }}</td>
            <td class="num">{{ $r['signed_up'] }}</td>
            @foreach ($r['days'] as $d)
                <td class="num">{{ $pct($d['pct']) }} @if ($d['eligible'] > 0)<span class="muted small">({{ $d['returned'] }}/{{ $d['eligible'] }})</span>@endif</td>
            @endforeach
        </tr>
    @endforeach
    </tbody>
</table>

<h2>How people log (30 days)</h2>
<table id="mix">
    <thead><tr><th></th><th class="num">Voice</th><th class="num">Typed</th><th class="num">Usual-meal chip</th></tr></thead>
    <tbody>
        <tr><td>Saved logs</td>@foreach ($mix['logs'] as $n)<td class="num">{{ $n }}</td>@endforeach</tr>
        <tr><td>Meals</td>@foreach ($mix['meals'] as $n)<td class="num">{{ $n }}</td>@endforeach</tr>
    </tbody>
</table>

<h2>Parser (30 days)</h2>
<p class="small muted">Voice and typed logs read by the language model. Abandoned = a draft left unsaved for over an hour.</p>
<p class="small" id="parser">
    <span class="pill">read {{ $parser['total'] }}</span>
    <span class="pill ok">saved {{ $parser['confirmed'] }} · {{ $pct($parser['confirmed_pct']) }}</span>
    <span class="pill">discarded {{ $parser['discarded'] }} · {{ $pct($parser['discarded_pct']) }}</span>
    <span class="pill">abandoned {{ $parser['abandoned'] }} · {{ $pct($parser['abandoned_pct']) }}</span>
    <span class="pill bad">failed {{ $parser['failed'] }} · {{ $pct($parser['failed_pct']) }}</span>
    @if ($parser['pending'] > 0)<span class="pill">open {{ $parser['pending'] }}</span>@endif
</p>

<h2>Food calories (30 days)</h2>
<p class="small" id="foods">
    <span class="pill">items {{ $foods['items'] }}</span>
    <span class="pill ok">from our food list {{ $foods['food_list'] }}</span>
    <span class="pill">users' own number {{ $foods['own'] }}</span>
    <span class="pill bad">unknown {{ $foods['unknown'] }}</span>
</p>
<p class="small muted">Foods people added in My foods, once {{ \App\Services\Admin\BetaMetrics::MIN_PEOPLE }}+ different people added the same one
    (their numbers stay private). Good candidates for the food list.</p>
@if ($foods['own_names']->isEmpty())
    <p class="muted">Nothing yet.</p>
@else
<table id="own-names">
    <thead><tr><th>Food</th><th class="num">People</th><th></th></tr></thead>
    <tbody>
    @foreach ($foods['own_names'] as $f)
        <tr><td>{{ $f->name }}</td><td class="num">{{ $f->people }}</td>
            <td><a href="{{ route('admin.foods', ['add' => $f->name]) }}#add">Add to food list</a></td></tr>
    @endforeach
    </tbody>
</table>
@endif

<h2>Weekly activity</h2>
<table id="weekly">
    <thead><tr><th>Week of</th><th class="num">People who logged</th><th class="num">Logs sent</th></tr></thead>
    <tbody>
    @foreach ($weekly as $w)
        <tr><td>{{ \Illuminate\Support\Carbon::parse($w['week'])->format('j M Y') }}</td><td class="num">{{ $w['active'] }}</td><td class="num">{{ $w['logs'] }}</td></tr>
    @endforeach
    </tbody>
</table>

@php($usd = fn ($v, $d = 4) => $v === null ? '—' : '$'.number_format($v, $d))
<h2>AI cost (30 days)</h2>
<p class="small muted">From recorded usage of every Groq and OpenAI-backup call (counts only) at the prices in <code>config/costs.php</code>
    ({{ $cost['prices_as_of'] }}; check groq.com/pricing and openai.com/api/pricing). Audio length is estimated from file size. Eval runs are not counted.</p>
<div class="grid" id="groq-cost">
    <div class="card kpi"><b>{{ $usd($cost['per_log'], 5) }}</b><span>per log · {{ $cost['logs'] }} logs</span></div>
    <div class="card kpi"><b>{{ $usd($cost['per_user_month']) }}</b><span>per person per month · {{ $cost['logs_per_user_day'] ?? '—' }} logs/day</span></div>
    <div class="card kpi"><b>{{ $usd($cost['cost']['total'], 2) }}</b><span>total · speech {{ $usd($cost['cost']['stt'], 2) }}, parse {{ $usd($cost['cost']['parse'], 2) }}</span></div>
    <div class="card kpi"><b>{{ $cost['tokens']['prompt_per_parse'] ?? '—' }} / {{ $cost['tokens']['completion_per_parse'] ?? '—' }}</b><span>tokens per parse, in / out · {{ $cost['calls']['failed'] }} failed calls</span></div>
</div>

@php($b = $cost['budget'])
<h2>Groq tokens this month ({{ $b['month'] }})</h2>
<div class="grid" id="groq-budget">
    <div class="card kpi"><b>{{ number_format($b['used']) }}</b><span>@if ($b['limit']) of {{ number_format($b['limit']) }} ({{ round($b['share'] * 100, 1) }} %) @else no budget set @endif</span>
        @if ($b['alert'])<span class="pill bad">Nearly used up: add keys, raise the plan, or set an OpenAI backup</span>@endif</div>
    <div class="card kpi"><b>{{ $cost['by_provider']['groq'] }} / {{ $cost['by_provider']['openai'] }}</b><span>calls answered by Groq / OpenAI backup (30 days)</span></div>
</div>
@endsection

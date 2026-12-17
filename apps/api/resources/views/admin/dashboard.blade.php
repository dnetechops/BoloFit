@extends('admin.layout')
@section('title', 'Overview')
@php($pct = fn ($v) => $v === null ? '—' : $v.'%')
@section('content')
<h1>Overview</h1>
<p class="sub">Last 7 days unless noted. Counts only: no one's logs are shown here.</p>

<div class="grid">
    <div class="card kpi"><b>{{ number_format($s['users']) }}</b><span>users · {{ $s['users_new_7d'] }} new</span></div>
    <div class="card kpi"><b>{{ number_format($s['users_active_7d']) }}</b><span>active (logged something)</span></div>
    <div class="card kpi"><b>{{ number_format($s['logs_7d']) }}</b><span>voice / text logs · {{ number_format($s['repeat_logs_7d']) }} from usual meals</span></div>
    <div class="card kpi"><b>{{ $pct($s['parse_ok_rate_7d']) }}</b><span>logs parsed OK (target ≥ 90%)</span></div>
    <div class="card kpi"><b>{{ $pct($s['food_match_rate_7d']) }}</b><span>foods with calories ({{ number_format($s['meal_items_7d']) }} items)</span></div>
    <div class="card kpi"><b>{{ number_format($s['health_connected']) }}</b><span>users syncing Health (all time)</span></div>
    <div class="card kpi"><b>{{ number_format($s['foods']) }}</b><span>foods in the database</span></div>
    <div class="card kpi"><b>{{ number_format($s['own_foods']) }}</b><span>own calories added by {{ number_format($s['own_food_users']) }} {{ \Illuminate\Support\Str::plural('person', $s['own_food_users']) }}</span></div>
    <div class="card kpi"><b>{{ number_format($s['waitlist']) }}</b><span>on the waitlist</span></div>
</div>

<h2>Logs by status</h2>
<p class="small muted">
    @forelse ($s['logs_by_status_7d'] as $status => $n)
        <span @class(['pill', 'ok' => $status === 'confirmed', 'bad' => $status === 'failed'])>{{ $status }} {{ $n }}</span>
    @empty
        No logs in the last 7 days.
    @endforelse
</p>

<h2>Waitlist by phone</h2>
<p class="small muted">
    @forelse ($s['waitlist_by_platform'] as $p => $n)<span class="pill">{{ $p }} {{ $n }}</span> @empty No signups yet. @endforelse
</p>

<h2>Foods people log that have no calories (30 days)</h2>
<p class="small muted">Only names logged by {{ \App\Services\Admin\AdminStats::MIN_PEOPLE_PER_FOOD }}+ different people. Add them to raise the match rate:
    as an alias when it is another name for a food we have, otherwise as a new food. New logs only; saved meals keep their kcal.</p>
@if ($unmatched->isEmpty())
    <p class="muted">Nothing yet.</p>
@else
<table>
    <thead><tr><th>Food</th><th class="num">Times</th><th class="num">People</th><th>Closest food</th><th></th></tr></thead>
    <tbody>
    @foreach ($unmatched as $f)
        <tr><td>{{ $f->name }}</td><td class="num">{{ $f->times }}</td><td class="num">{{ $f->people }}</td>
            <td>
                @if ($f->closest)
                    <form method="post" action="{{ route('admin.foods.alias', $f->closest) }}" class="inline">
                        @csrf
                        <input type="hidden" name="alias" value="{{ $f->name }}">
                        <button type="submit">Add as alias of {{ $f->closest->name }}</button>
                    </form>
                @else
                    <span class="muted">—</span>
                @endif
            </td>
            <td><a href="{{ route('admin.foods', ['add' => $f->name]) }}#add">Add as new food</a></td></tr>
    @endforeach
    </tbody>
</table>
@endif
@endsection

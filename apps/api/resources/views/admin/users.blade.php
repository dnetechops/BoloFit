@extends('admin.layout')
@section('title', 'Users')
@section('content')
<h1>Users</h1>
<p class="sub">{{ number_format($users->total()) }} accounts. Activity counts only; logs stay private to each user.</p>
<form class="row" method="get">
    <input type="search" name="q" value="{{ $q }}" placeholder="Search name or email" aria-label="Search users">
    <button type="submit">Search</button>
    @if ($q)<a class="btn ghost" href="{{ route('admin.users') }}">Clear</a>@endif
</form>
<table>
    <thead><tr><th>Name</th><th>Email</th><th>Timezone</th><th>Joined</th><th class="num">Logs</th><th>Last log</th><th>Health</th></tr></thead>
    <tbody>
    @forelse ($users as $u)
        <tr>
            <td>{{ $u->name }}</td>
            <td>{{ $u->email }}</td>
            <td class="small">{{ $u->timezone }}</td>
            <td class="small">{{ $u->created_at?->format('Y-m-d') }}</td>
            <td class="num">{{ $u->voice_logs_count }}</td>
            <td class="small">{{ $u->voice_logs_max_created_at ? \Illuminate\Support\Carbon::parse($u->voice_logs_max_created_at)->diffForHumans() : '—' }}</td>
            <td>@if ($u->daily_metrics_exists)<span class="pill ok">synced</span>@else<span class="pill">no</span>@endif</td>
        </tr>
    @empty
        <tr><td colspan="7" class="muted">No users{{ $q ? ' match "'.$q.'"' : '' }}.</td></tr>
    @endforelse
    </tbody>
</table>
@include('admin.pager', ['page' => $users])
@endsection

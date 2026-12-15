@extends('admin.layout')
@section('title', 'Waitlist')
@section('content')
<h1>Waitlist</h1>
<p class="sub">{{ number_format($signups->total()) }} signups{{ $platform ? ' for '.$platform.' (including "both")' : '' }}. Launch email only: see the privacy policy.</p>
<form class="row" method="get">
    <select name="platform" aria-label="Phone">
        <option value="">All phones</option>
        <option value="iphone" @selected($platform === 'iphone')>iPhone</option>
        <option value="android" @selected($platform === 'android')>Android</option>
    </select>
    <button type="submit">Filter</button>
    <a class="btn ghost" href="{{ route('admin.waitlist.export', array_filter(['platform' => $platform])) }}">Download CSV</a>
</form>
<table>
    <thead><tr><th>Email</th><th>Phone</th><th>Form</th><th>Signed up</th></tr></thead>
    <tbody>
    @forelse ($signups as $s)
        <tr><td>{{ $s->email }}</td><td><span class="pill">{{ $s->platform }}</span></td><td class="small">{{ $s->source ?? '—' }}</td><td class="small">{{ $s->created_at?->format('Y-m-d H:i') }}</td></tr>
    @empty
        <tr><td colspan="4" class="muted">No signups yet.</td></tr>
    @endforelse
    </tbody>
</table>
@include('admin.pager', ['page' => $signups])
@endsection

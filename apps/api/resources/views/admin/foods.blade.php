@extends('admin.layout')
@section('title', 'Foods')
@section('content')
<h1>Foods</h1>
<p class="sub">What the voice log matches calories against. Changes apply to new logs and edits; saved meals keep their calories.</p>

<form class="row" method="get">
    <input type="search" name="q" value="{{ $q }}" placeholder="Search foods" aria-label="Search foods">
    <button type="submit">Search</button>
    @if ($q)<a class="btn ghost" href="{{ route('admin.foods') }}">Clear</a>@endif
</form>
<table>
    <thead><tr><th>Name</th><th>Also matches</th><th class="num">kcal / serving</th><th class="num">kcal / 100 g·ml</th><th>Source</th><th></th></tr></thead>
    <tbody>
    @forelse ($foods as $f)
        <tr>
            <td><b>{{ $f->name }}</b></td>
            <td class="small muted">{{ implode(', ', $f->aliases ?? []) ?: '—' }}</td>
            <td class="num">{{ $f->kcal_per_serving !== null ? rtrim(rtrim(number_format($f->kcal_per_serving, 1), '0'), '.').' / '.$f->serving_unit : '—' }}</td>
            <td class="num">{{ $f->kcal_per_100 !== null ? rtrim(rtrim(number_format($f->kcal_per_100, 1), '0'), '.') : '—' }}</td>
            <td><span class="pill">{{ $f->source }}</span></td>
            <td><a href="{{ route('admin.foods.edit', $f) }}">Edit</a></td>
        </tr>
    @empty
        <tr><td colspan="6" class="muted">No foods{{ $q ? ' match "'.$q.'"' : '' }}.</td></tr>
    @endforelse
    </tbody>
</table>
@include('admin.pager', ['page' => $foods])

<h2 id="add">Add a food</h2>
<div class="card">
    @include('admin.food-form', ['food' => null, 'action' => route('admin.foods.store'), 'name' => old('name', $prefill)])
</div>
@endsection

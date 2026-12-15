@extends('admin.layout')
@section('title', 'Edit '.$food->name)
@section('content')
<p class="small"><a href="{{ route('admin.foods') }}">← Foods</a></p>
<h1>Edit {{ $food->name }}</h1>
<p class="sub">Saved meals keep the calories they were logged with.</p>
<div class="card">
    @include('admin.food-form', ['food' => $food, 'action' => route('admin.foods.update', $food), 'name' => old('name', $food->name)])
</div>
@endsection

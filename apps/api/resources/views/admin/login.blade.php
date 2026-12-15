@extends('admin.layout')
@section('title', 'Sign in')
@section('content')
<div class="card" style="max-width: 380px; margin: 40px auto;">
    <h1>Admin sign in</h1>
    <p class="sub">Use your {{ config('app.name') }} account. Only accounts on the admin list can get in.</p>
    <form method="post" action="{{ route('admin.login.attempt') }}" style="display: grid; gap: 12px;">
        @csrf
        <label class="muted small" style="display: grid; gap: 4px;">Email
            <input type="email" name="email" value="{{ old('email') }}" required autofocus autocomplete="username"></label>
        <label class="muted small" style="display: grid; gap: 4px;">Password
            <input type="password" name="password" required autocomplete="current-password"></label>
        <button type="submit">Sign in</button>
    </form>
</div>
@endsection

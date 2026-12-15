{{-- Waitlist signup. Plain HTML form: POST /waitlist, which redirects back to /?waitlist=joined|invalid|busy#<anchor>. --}}
@php
    $status = request()->query('waitlist');
    $onDark = $onDark ?? false;
@endphp
<div class="waitlist{{ $onDark ? ' on-dark' : '' }}" @if ($source === 'hero') id="join" @endif>
    @if ($status === 'joined')
        <div class="wl-done" role="status">
            <span class="wl-tick" aria-hidden="true"><svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12l5 5 9-10"/></svg></span>
            <div><b>You're on the list.</b><span>We'll email you when {{ config('app.name') }} launches. Nothing else.</span></div>
        </div>
    @else
        <form method="post" action="{{ route('waitlist.store') }}" class="wl-form" novalidate>
            <input type="hidden" name="source" value="{{ $source }}">
            <fieldset class="wl-platforms">
                <legend class="sr-only">Which phone do you use?</legend>
                @foreach (['iphone' => 'iPhone', 'android' => 'Android', 'both' => 'Both'] as $value => $label)
                    <label><input type="radio" name="platform" value="{{ $value }}" @checked($value === 'both')><span>{{ $label }}</span></label>
                @endforeach
            </fieldset>
            <div class="wl-row">
                <label class="sr-only" for="wl-email-{{ $source }}">Email address</label>
                <input id="wl-email-{{ $source }}" type="email" name="email" required maxlength="254" autocomplete="email" inputmode="email" placeholder="you@email.com"
                       @if (in_array($status, ['invalid', 'busy'], true)) aria-invalid="true" aria-describedby="wl-msg-{{ $source }}" @endif>
                <button type="submit">Join the waitlist</button>
            </div>
            {{-- Honeypot: people never see it; bots fill it in. --}}
            <div class="wl-hp" aria-hidden="true"><label>Website <input type="text" name="website" tabindex="-1" autocomplete="off"></label></div>
            @if ($status === 'invalid')
                <p class="wl-msg" id="wl-msg-{{ $source }}" role="alert">That email doesn't look right. Please check it and try again.</p>
            @elseif ($status === 'busy')
                <p class="wl-msg" id="wl-msg-{{ $source }}" role="alert">Too many tries from this network. Please wait a minute and try again.</p>
            @endif
            <p class="wl-fine">Launch news only, no spam. See our <a href="{{ route('privacy') }}#waitlist">Privacy Policy</a>.</p>
        </form>
    @endif
</div>

{{-- Horizontal lockup: mark + "Bolo" (ink) "Fit" (teal). $dark = on navy. --}}
@php($name = config('app.name'))
<a class="logo{{ ($dark ?? false) ? ' dark' : '' }}" href="{{ route('home') }}" aria-label="{{ $name }} home">
    @include('site.partials.mark', ['size' => $size ?? 34, 'dark' => $dark ?? false])
    <span class="wordmark">@if (str_ends_with($name, 'Fit') && strlen($name) > 3){{ substr($name, 0, -3) }}<span class="fit">Fit</span>@else{{ $name }}@endif</span>
</a>

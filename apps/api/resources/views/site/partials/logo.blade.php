<a class="logo" href="{{ route('home') }}" aria-label="{{ config('app.name') }} home">
    @include('site.partials.mark', ['size' => 24, 'id' => $id ?? 'logo'])
    <span class="wordmark">{{ config('app.name') }}</span>
</a>

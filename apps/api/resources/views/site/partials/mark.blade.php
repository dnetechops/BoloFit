{{-- BoloFit mark: a "b" for Bolo whose bowl is a speech bubble holding a voice wave. Source: design/brand/logo/bolofit-mark.svg --}}
<svg class="mark" viewBox="242 162 556 736" width="{{ $size ?? 28 }}" height="{{ round(($size ?? 28) * 736 / 556) }}" aria-hidden="true" focusable="false">
    <defs><linearGradient id="mk-{{ $id ?? 'a' }}" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#22C58B"/><stop offset="1" stop-color="#0A7F58"/></linearGradient></defs>
    <path fill="{{ ($white ?? false) ? '#fff' : 'url(#mk-'.($id ?? 'a').')' }}" d="M250 236a56 56 0 0 1 112 0V503A230 230 0 1 1 445 819L250 880z"/>
    <g fill="{{ ($white ?? false) ? '#0E9F6E' : '#fff' }}"><rect x="454" y="565" width="48" height="110" rx="24"/><rect x="536" y="515" width="48" height="210" rx="24"/><rect x="618" y="545" width="48" height="150" rx="24"/></g>
</svg>

{{-- BoloFit mark: speech bubble + heartbeat + leaf (brand kit). Source: design/brand/logo/bolofit-mark.svg.
     $dark = true for navy backgrounds (white heartbeat). --}}
@php($beat = ($dark ?? false) ? '#FFFFFF' : '#153746')
<svg class="mark" viewBox="12 11 154 154" width="{{ $size ?? 32 }}" height="{{ $size ?? 32 }}" aria-hidden="true" focusable="false"><g stroke-linecap="round" stroke-linejoin="round" fill="none">
<path d="M78 38 C49 38 27 59 27 86 C27 110 44 128 67 133 L60 153 L88 135 C115 132 132 111 132 85 C132 58 110 38 82 38" stroke="#19B6A4" stroke-width="13"/>
<path d="M40 88 H57 L66 72 L77 105 L89 82 L98 88 H116" stroke="{{ $beat }}" stroke-width="7"/>
<path d="M87 117 C96 93 115 78 140 75 C138 100 123 120 97 127 Z" fill="#B9DE72" stroke="#153746" stroke-width="4"/>
<path d="M100 119 L128 84" stroke="#19B6A4" stroke-width="4"/>
<path d="M117 34 L121 21 M134 42 L145 31 M143 57 L157 53" stroke="#FF806B" stroke-width="7"/></g></svg>

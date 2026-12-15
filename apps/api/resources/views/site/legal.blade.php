@extends('site.layout')

@section('styles')
    .legal { max-width: 760px; padding: 28px 0 64px; }
    .legal-head { display: flex; gap: 16px; align-items: center; margin-bottom: 8px; }
    .legal-head .badge { width: 56px; height: 56px; border-radius: 16px; background: var(--tint); color: var(--primary); display: grid; place-items: center; }
    .legal h1 { font-size: clamp(30px, 5vw, 42px); margin: 0; }
    .meta { color: var(--muted); font-size: 14px; margin: 4px 0 24px; }
    .draft { background: #FFF4E5; color: #7A3E00; border: 1px solid #FFD8A8; border-radius: 12px; padding: 12px 16px; font-size: 14px; margin-bottom: 24px; }
    @media (prefers-color-scheme: dark) { .draft { background: #2A1A08; color: #FFD8A8; border-color: #5A3410; } }
    .toc { background: var(--surface); border: 1px solid var(--line); border-radius: 14px; padding: 16px 20px; margin-bottom: 28px; }
    .toc ol { margin: 6px 0 0; padding-left: 20px; columns: 2; column-gap: 28px; }
    .toc a { text-decoration: none; }
    .legal h2 { font-size: 22px; margin: 34px 0 8px; scroll-margin-top: 20px; }
    .legal p, .legal li { color: var(--text); }
    .legal ul { padding-left: 20px; }
    .legal li { margin: 4px 0; }
    .legal table { width: 100%; border-collapse: collapse; font-size: 15px; margin: 8px 0; }
    .legal th, .legal td { text-align: left; padding: 10px; border-bottom: 1px solid var(--line); vertical-align: top; }
    .legal th { color: var(--muted); font-weight: 600; }
    mark.todo { background: #FFE8CC; color: #7A3E00; padding: 0 4px; border-radius: 4px; }
    @media (max-width: 560px) { .toc ol { columns: 1; } .legal table { font-size: 14px; } }
@endsection

@section('content')
<div class="wrap">
    <article class="legal">
        <div class="legal-head">
            <div class="badge">@include('site.partials.icon', ['name' => $icon, 'size' => 30])</div>
            <h1>@yield('heading')</h1>
        </div>
        <p class="meta">Effective {{ \Illuminate\Support\Carbon::parse(config('legal.effective_date'))->format('j F Y') }} · {{ config('app.name') }} by {{ config('legal.company') }}</p>
        @if (config('legal.draft'))
            <div class="draft" role="note"><strong>Draft.</strong> {{ config('app.name') }} is in private testing and this document is pending legal review. Highlighted items are still to be confirmed.</div>
        @endif
        @yield('body')
    </article>
</div>
@endsection

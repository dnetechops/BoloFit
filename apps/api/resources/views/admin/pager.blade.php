@if ($page->hasPages())
<div class="pager small">
    @if ($page->previousPageUrl())<a class="btn ghost" href="{{ $page->previousPageUrl() }}">← Newer</a>@endif
    <span class="muted">Page {{ $page->currentPage() }} of {{ $page->lastPage() }}</span>
    @if ($page->nextPageUrl())<a class="btn ghost" href="{{ $page->nextPageUrl() }}">Older →</a>@endif
</div>
@endif

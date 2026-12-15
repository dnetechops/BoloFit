@extends('admin.layout')
@section('title', 'API console')
@push('head')
    <link rel="stylesheet" href="/vendor/swagger-ui/swagger-ui.css">
    <style>.swagger-ui .topbar { display: none; } .swagger-ui .info { margin: 8px 0 20px; } #swagger { background: #fff; border: 1px solid var(--line); border-radius: 14px; padding: 4px 8px; }</style>
@endpush
@section('content')
<h1>API console</h1>
<p class="sub">
    The shared contract (<code>packages/contracts/openapi.yaml</code>), live against this server.
    To call signed-in endpoints: run <b>POST /auth/login</b> with a <b>test account</b>, copy <code>data.token</code>, click <b>Authorize</b> and paste it.
    Calls are real: voice logs use Groq credits, and DELETE /me deletes that account.
</p>
<div id="swagger" data-spec="{{ route('admin.api.spec') }}"></div>
<script src="/vendor/swagger-ui/swagger-ui-bundle.js"></script>
<script src="/vendor/swagger-ui/init.js"></script>
@endsection

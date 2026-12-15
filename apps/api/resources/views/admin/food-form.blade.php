<form method="post" action="{{ $action }}">
    @csrf
    @if ($food) @method('put') @endif
    <div class="row">
        <label>Name (lowercase, as people say it)<input name="name" value="{{ $name }}" required maxlength="100" placeholder="e.g. poha"></label>
        <label>Also matches (comma-separated)<input name="aliases" value="{{ old('aliases', implode(', ', $food?->aliases ?? [])) }}" maxlength="500" placeholder="e.g. chapati, phulka" size="28"></label>
    </div>
    <div class="row">
        <label>kcal per serving<input name="kcal_per_serving" value="{{ old('kcal_per_serving', $food?->kcal_per_serving) }}" inputmode="decimal" size="8"></label>
        <label>Serving unit<input name="serving_unit" value="{{ old('serving_unit', $food?->serving_unit) }}" maxlength="20" placeholder="piece, bowl, plate, cup" size="16"></label>
        <label>kcal per 100 g/ml<input name="kcal_per_100" value="{{ old('kcal_per_100', $food?->kcal_per_100) }}" inputmode="decimal" size="8"></label>
        <button type="submit">{{ $food ? 'Save' : 'Add food' }}</button>
    </div>
    <p class="small muted">Give kcal per serving (with its unit), per 100 g/ml, or both. "2 rotis" uses the serving; "200 g rice" uses per 100.</p>
</form>

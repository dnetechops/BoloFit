<?php

namespace App\Http\Requests\Web\Admin;

use App\Models\Food;
use Closure;
use Illuminate\Foundation\Http\FormRequest;

/** Add one alias to a food. A name may belong to only one food (FoodMatcher takes the first match). */
class AddFoodAliasRequest extends FormRequest
{
    protected function prepareForValidation(): void
    {
        $this->merge(['alias' => mb_strtolower(trim((string) $this->input('alias')))]);
    }

    /** @return array<string, mixed> */
    public function rules(): array
    {
        return [
            'alias' => ['required', 'string', 'max:100', function (string $attr, string $value, Closure $fail) {
                if (Food::query()->where('name', $value)->orWhereJsonContains('aliases', $value)->exists()) {
                    $fail('That name already belongs to a food.');
                }
            }],
        ];
    }
}

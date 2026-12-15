<?php

namespace App\Http\Requests\Web\Admin;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

/** Add or edit a food. A food needs kcal per serving (with its unit) or per 100 g/ml, or both. */
class SaveFoodRequest extends FormRequest
{
    protected function prepareForValidation(): void
    {
        $blankToNull = fn ($v) => is_string($v) && trim($v) === '' ? null : $v;
        $this->merge([
            'name' => mb_strtolower(trim((string) $this->input('name'))),
            'serving_unit' => $blankToNull($this->input('serving_unit')),
            'kcal_per_serving' => $blankToNull($this->input('kcal_per_serving')),
            'kcal_per_100' => $blankToNull($this->input('kcal_per_100')),
        ]);
    }

    /** @return array<string, mixed> */
    public function rules(): array
    {
        $food = $this->route('food');

        return [
            'name' => ['required', 'string', 'max:100', Rule::unique('foods', 'name')->ignore($food)],
            'aliases' => ['nullable', 'string', 'max:500'],
            'kcal_per_serving' => ['nullable', 'required_without:kcal_per_100', 'required_with:serving_unit', 'numeric', 'gt:0', 'max:5000'],
            'serving_unit' => ['nullable', 'required_with:kcal_per_serving', 'string', 'max:20'],
            'kcal_per_100' => ['nullable', 'required_without:kcal_per_serving', 'numeric', 'gt:0', 'max:1000'],
        ];
    }

    /** @return array<string, string> */
    public function messages(): array
    {
        return [
            'kcal_per_serving.required_without' => 'Give kcal per serving or per 100 g/ml.',
            'kcal_per_100.required_without' => 'Give kcal per serving or per 100 g/ml.',
        ];
    }
}

<?php

namespace App\Http\Requests\Api\V1;

use App\Services\VoiceLog\FoodSearch;
use Illuminate\Validation\Validator;

/** POST /my-foods: calories for one unit of a food (per 100 for g / ml). Same name + unit replaces it. */
class StoreOwnFoodRequest extends AuthenticatedRequest
{
    /** @return array<string, mixed> */
    public function rules(): array
    {
        return [
            'name' => ['required', 'string', 'max:80'],
            'unit' => ['nullable', 'string', 'max:20'],
            'kcal' => ['required', 'numeric', 'min:0', 'max:5000'],
        ];
    }

    public function after(): array
    {
        return [function (Validator $v) {
            if (! $v->errors()->has('name') && FoodSearch::key((string) $this->input('name')) === '') {
                $v->errors()->add('name', 'Enter the food\'s name.');
            }
        }];
    }

    /** @return array<string, string> */
    public function messages(): array
    {
        return ['kcal.max' => 'Enter up to 5000 kcal.', 'kcal.min' => 'Calories can\'t be negative.'];
    }
}

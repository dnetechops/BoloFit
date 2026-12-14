<?php

namespace App\Http\Requests\Api\V1;

use Illuminate\Foundation\Http\FormRequest;

/** GET /days/{date}: `date` is YYYY-MM-DD or "today" (in the user's profile timezone). */
class ShowDayRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user() !== null;
    }

    protected function prepareForValidation(): void
    {
        $this->merge(['date' => $this->route('date')]);
    }

    /** @return array<string, mixed> */
    public function rules(): array
    {
        return [
            'date' => ['required', 'string', function (string $attr, mixed $value, \Closure $fail) {
                if ($value === 'today') {
                    return;
                }
                $d = \DateTimeImmutable::createFromFormat('!Y-m-d', (string) $value);
                if (! $d || $d->format('Y-m-d') !== $value || $d->format('Y') < 2000) {
                    $fail('The date must be YYYY-MM-DD or "today".');
                }
            }],
        ];
    }
}

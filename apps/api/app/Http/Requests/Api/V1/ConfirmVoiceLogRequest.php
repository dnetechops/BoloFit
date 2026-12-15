<?php

namespace App\Http\Requests\Api\V1;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

/**
 * POST /voice-logs/{id}/confirm: the draft as the user edited it on the confirmation card.
 * Shape = voice-log.schema.json. The client may drop entries, edit numbers and add food items;
 * calories are recomputed server-side (DraftReconciler), so client kcal values are ignored.
 */
class ConfirmVoiceLogRequest extends FormRequest
{
    private const DAYS = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];

    public function authorize(): bool
    {
        return $this->user() !== null;
    }

    /** @return array<string, mixed> */
    public function rules(): array
    {
        $e = 'draft.entries.*.';
        $type = 'draft.entries.*.type';

        return [
            'draft' => ['required', 'array'],
            'draft.entries' => ['present', 'array', 'max:20'],
            $e.'type' => ['required', 'in:meal,exercise,water,sleep'],
            $e.'logged_at' => ['nullable', 'date'],
            $e.'meal_slot' => ['nullable', 'in:breakfast,lunch,dinner,snack'],
            $e.'note' => ['nullable', 'string', 'max:500'],

            $e.'food_items' => ["exclude_unless:{$type},meal", 'required', 'array', 'min:1', 'max:30'],
            $e.'food_items.*.name' => ['required', 'string', 'max:100'],
            $e.'food_items.*.qty' => ['nullable', 'numeric', 'gt:0', 'max:10000'],
            $e.'food_items.*.unit' => ['nullable', 'string', 'max:20'],

            $e.'exercise_name' => ["exclude_unless:{$type},exercise", 'required', 'string', 'max:100'],
            $e.'duration_min' => ['nullable', 'numeric', 'gt:0', 'max:1440'],
            $e.'distance_km' => ['nullable', 'numeric', 'gt:0', 'max:1000'],
            $e.'sets' => ['nullable', 'integer', 'between:1,100'],
            $e.'reps' => ['nullable', 'integer', 'between:1,1000'],
            $e.'weight_kg' => ['nullable', 'numeric', 'gt:0', 'max:1000'],

            $e.'water_ml' => ["exclude_unless:{$type},water", 'required', 'numeric', 'between:1,10000'],
            $e.'sleep_hours' => ["exclude_unless:{$type},sleep", 'required', 'numeric', 'gt:0', 'max:24'],

            'draft.schedule_changes' => ['present', 'array', 'max:10'],
            'draft.schedule_changes.*.action' => ['required', 'in:add,update,remove'],
            'draft.schedule_changes.*.type' => ['required', 'in:meal,gym,exercise,water,sleep,custom'],
            'draft.schedule_changes.*.label' => ['required', 'string', 'max:50'],
            'draft.schedule_changes.*.time' => ['nullable', 'date_format:H:i'],
            'draft.schedule_changes.*.days' => ['present', 'array'],
            'draft.schedule_changes.*.days.*' => [Rule::in(self::DAYS)],
        ];
    }

    /** The validated draft, keyed like the parser output. */
    public function draft(): array
    {
        return $this->validated('draft');
    }
}

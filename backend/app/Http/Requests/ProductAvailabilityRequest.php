<?php

namespace App\Http\Requests;

use Illuminate\Contracts\Validation\ValidationRule;
use Illuminate\Foundation\Http\FormRequest;

class ProductAvailabilityRequest extends FormRequest
{
    /**
     * Determine if the user is authorized to make this request.
     */
    public function authorize(): bool
    {
        return true;
    }

    /**
     * Get the validation rules that apply to the request.
     *
     * @return array<string, ValidationRule|array<mixed>|string>
     */
    public function rules(): array
    {
        return $this->route()->getActionMethod() === 'unavailableDates'
            ? ['month' => ['required', 'date_format:Y-m', 'after_or_equal:2000-01', 'before:2100-01']]
            : self::rangeRules();
    }

    /** @return array<string, list<string>> */
    public static function rangeRules(bool $optional = false): array
    {
        return [
            'start_date' => [$optional ? 'required_with:end_date' : 'required', 'date_format:Y-m-d', 'after_or_equal:today'],
            'end_date' => [$optional ? 'required_with:start_date' : 'required', 'date_format:Y-m-d', 'after_or_equal:start_date', 'before_or_equal:'.today()->addYear()->toDateString()],
        ];
    }
}

<?php

namespace App\Http\Requests;

use App\Models\Product;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class ProductIndexRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'category' => [
                'nullable',
                'integer',
                'exists:categories,id',
            ],
            'status' => [
                'nullable',
                Rule::in(['active', 'inactive']),
            ],
            'search' => [
                'nullable',
                'string',
                'max:100',
            ],
            'recommended_for' => [
                'nullable',
                'string',
                Rule::in(array_keys(Product::RECOMMENDATION_DESTINATIONS)),
            ],
            'sort' => [
                'nullable',
                Rule::in(['popular', 'latest', 'name']),
            ],
            'per_page' => [
                'nullable',
                'integer',
                'min:1',
                'max:100',
            ],
            ...ProductAvailabilityRequest::rangeRules(optional: true),
        ];
    }
}
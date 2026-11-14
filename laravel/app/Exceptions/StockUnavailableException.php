<?php

namespace App\Exceptions;

use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;

class StockUnavailableException extends ValidationException
{
    /** @param array{product_id: int, product_name: string, requested_quantity: int, available_quantity: int, start_date: string, end_date: string, first_unavailable_date: string} $details */
    public function __construct(string $field, string $message, public readonly array $details)
    {
        $validator = validator([], []);
        $validator->errors()->add($field, $message);
        parent::__construct($validator);
    }

    public function render(Request $request): JsonResponse|false
    {
        if (! $request->is('api/*')) {
            return false;
        }

        return response()->json([
            'message' => $this->getMessage(),
            'code' => 'stock_unavailable',
            'errors' => $this->errors(),
            'data' => $this->details,
        ], 422);
    }
}

<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\ProductAvailabilityRequest;
use App\Models\Product;
use App\Services\StockAvailability;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;

class ProductAvailabilityController extends Controller
{
    public function show(ProductAvailabilityRequest $request, Product $product, StockAvailability $availability): JsonResponse
    {
        abort_unless($product->is_active && $product->category?->is_active, 404);

        return response()->json(['data' => $availability->daily($product, $request->validated('start_date'), $request->validated('end_date'))]);
    }

    public function unavailableDates(ProductAvailabilityRequest $request, Product $product, StockAvailability $availability): JsonResponse
    {
        abort_unless($product->is_active && $product->category?->is_active, 404);
        $month = CarbonImmutable::createFromFormat('!Y-m', $request->validated('month'));
        $days = $availability->daily($product, $month->toDateString(), $month->endOfMonth()->toDateString())['days'];

        return response()->json(['data' => [
            'product_id' => $product->id, 'month' => $request->validated('month'),
            'unavailable_dates' => collect($days)->where('available', 0)->pluck('date')->all(),
        ]]);
    }
}

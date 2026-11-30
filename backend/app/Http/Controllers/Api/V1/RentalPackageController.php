<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\RentalPackage;
use App\Http\Resources\ProductResource;
use App\Services\StockAvailability;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class RentalPackageController extends Controller
{
    private function activePackages()
    {
        return RentalPackage::query()
            ->where('is_active', true)
            ->whereHas('products')
            ->whereDoesntHave('products', function ($query) {
                $query->where(function ($query) {
                    $query->where('products.is_active', false)
                        ->orWhereDoesntHave('category', function ($query) {
                            $query->where('is_active', true);
                        });
                });
            })
            ->with('products.category');
    }

    public function index(): JsonResponse
    {
        $packages = $this->activePackages()
            ->orderBy('sort_order')
            ->orderBy('id')
            ->get();

        return response()->json([
            'data' => $packages->map(
                fn ($package) => $this->formatPackage($package)
            ),
        ]);
    }

    public function show(int $package): JsonResponse
    {
        $rentalPackage = $this->activePackages()
            ->findOrFail($package);

        return response()->json([
            'data' => $this->formatPackage($rentalPackage),
        ]);
    }

    public function availability(
        Request $request,
        int $package,
        StockAvailability $availability
    ): JsonResponse {
        $validated = $request->validate([
            'start_date' => [
                'required',
                'date_format:Y-m-d',
                'after_or_equal:today',
            ],
            'end_date' => [
                'required',
                'date_format:Y-m-d',
                'after_or_equal:start_date',
                'before_or_equal:'.today()->addYear()->toDateString(),
            ],
        ]);

        $rentalPackage = $this->activePackages()
            ->findOrFail($package);

        $items = [];

        foreach ($rentalPackage->products as $product) {
            $result = $availability->daily(
                $product,
                $validated['start_date'],
                $validated['end_date']
            );

            $required = (int) $product->pivot->quantity;
            $available = (int) $result['minimum_available'];

            $items[] = [
                'product_id' => $product->id,
                'product_name' => $product->name,
                'required_quantity' => $required,
                'available_quantity' => $available,
                'is_available' => $required > 0
                    && $available >= $required,
                'available_packages' => $required > 0
                    ? intdiv($available, $required)
                    : 0,
            ];
        }

        $maximum = collect($items)->min('available_packages') ?? 0;

        return response()->json([
            'data' => [
                'package_id' => $rentalPackage->id,
                'start_date' => $validated['start_date'],
                'end_date' => $validated['end_date'],
                'is_available' => $maximum > 0,
                'available_packages' => $maximum,
                'items' => $items,
            ],
        ]);
    }

    private function formatPackage(RentalPackage $package): array
    {
        return [
            'id' => $package->id,
            'name' => $package->name,
            'slug' => $package->slug,
            'description' => $package->description,
            'capacity' => $package->capacity,
            'image' => $package->image,
            'price_per_day' => $package->price_per_day,
            'total_items' => (int) $package->products
                ->sum('pivot.quantity'),
            'is_active' => $package->is_active,
            'items' => $package->products->map(function ($product) {
                return [
                    'product' => new ProductResource($product),
                    'quantity' => (int) $product->pivot->quantity,
                    'subtotal_per_day' => $product->price_per_day
                        * $product->pivot->quantity,
                ];
            })->values(),
        ];
    }
}
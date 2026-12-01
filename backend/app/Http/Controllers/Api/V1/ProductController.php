<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\ProductIndexRequest;
use App\Http\Resources\ProductResource;
use App\Models\Product;
use App\Services\StockAvailability;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class ProductController extends Controller
{
    public function index(
        ProductIndexRequest $request,
        StockAvailability $availability
    ): AnonymousResourceCollection {
        $query = Product::query()
            ->with('category')
            ->withSum(['orderItems as total_rented' => function ($q): void {
                $q->whereHas('order', fn ($order) =>
                    $order->whereNotIn('status', ['cancelled', 'rejected'])
                );
            }], 'quantity')
            ->whereHas('category', fn ($query) =>
                $query->where('is_active', true)
            );

        $query->where(
            'is_active',
            $request->validated('status', 'active') !== 'inactive'
        );

        // Filter kategori.
        $query->when(
            $request->validated('category'),
            fn ($query, $id) =>
                $query->where('category_id', $id)
        );

        // Search nama, deskripsi, dan kategori.
        $query->when(
            $request->validated('search'),
            function ($query, $term) {
                $query->where(function ($search) use ($term) {
                    $search
                        ->where('name', 'like', '%'.$term.'%')
                        ->orWhere('description', 'like', '%'.$term.'%')
                        ->orWhereHas('category', fn ($category) =>
                            $category->where('name', 'like', '%'.$term.'%')
                        );
                });
            }
        );

        // Filter tujuan camping.
        $query->when(
            $request->validated('recommended_for'),
            function ($query, $purpose) {
                $query
                    ->whereJsonContains('recommended_for', $purpose)
                    ->where('stock', '>', 0);
            }
        );

        // Filter ketersediaan berdasarkan tanggal.
        if ($request->validated('start_date')) {
            $ids = [];

            (clone $query)
                ->withoutEagerLoads()
                ->select(['id', 'stock'])
                ->chunkById(
                    500,
                    function ($products) use (
                        $request,
                        $availability,
                        &$ids
                    ): void {
                        array_push(
                            $ids,
                            ...$availability->availableProductIds(
                                $products,
                                $request->validated('start_date'),
                                $request->validated('end_date')
                            )
                        );
                    }
                );

            $query->whereIn('id', $ids);
        }

        // Sorting Popular Gear.
        match ($request->validated('sort')) {
            'popular' => $query->orderByDesc('total_rented')->orderByDesc('id'),
            'latest' => $query->orderByDesc('created_at')->orderByDesc('id'),
            default => $query->orderBy('name'),
        };

        return ProductResource::collection(
            $query
                ->paginate($request->integer('per_page', 15))
                ->withQueryString()
        );
    }

    public function show(Product $product): ProductResource
    {
        abort_unless(
            $product->is_active &&
            $product->category?->is_active,
            404
        );

        $product->load('category')->loadSum(
            ['orderItems as total_rented' => function ($q): void {
                $q->whereHas('order', fn ($order) =>
                    $order->whereNotIn('status', ['cancelled', 'rejected'])
                );
            }],
            'quantity'
        );

        return new ProductResource($product);
    }
}

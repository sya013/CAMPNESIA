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
    public function index(ProductIndexRequest $request, StockAvailability $availability): AnonymousResourceCollection
    {
        $query = Product::query()->with('category')->whereHas('category', fn ($query) => $query->where('is_active', true));
        $query->where('is_active', $request->validated('status', 'active') !== 'inactive');
        $query->when($request->validated('category'), fn ($query, $id) => $query->where('category_id', $id));
        $query->when($request->validated('search'), fn ($query, $term) => $query->where('name', 'like', '%'.$term.'%'));
        if ($request->validated('start_date')) {
            $ids = [];
            (clone $query)->withoutEagerLoads()->select(['id', 'stock'])->chunkById(500, function ($products) use ($request, $availability, &$ids): void {
                array_push($ids, ...$availability->availableProductIds($products, $request->validated('start_date'), $request->validated('end_date')));
            });
            $query->whereIn('id', $ids);
        }

        return ProductResource::collection($query->orderBy('name')->paginate($request->integer('per_page', 15))->withQueryString());
    }

    public function show(Product $product): ProductResource
    {
        abort_unless($product->is_active && $product->category?->is_active, 404);

        return new ProductResource($product->load('category'));
    }
}

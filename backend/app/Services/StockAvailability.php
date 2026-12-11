<?php

namespace App\Services;

use App\Models\Order;
use App\Models\OrderItem;
use App\Models\Product;
use Carbon\CarbonImmutable;
use Illuminate\Database\Eloquent\Builder;

class StockAvailability
{
    /** @return Builder<OrderItem> */
    public function reservationQuery(): Builder
    {
        return OrderItem::query()->join('orders', 'orders.id', '=', 'order_items.order_id')
            ->whereIn('orders.status', Order::RESERVING_STATUSES)
            ->where(fn ($query) => $query->where('orders.status', '!=', 'pending')
                ->orWhereNull('orders.payment_due_at')->orWhere('orders.payment_due_at', '>=', now())
                ->orWhereExists(fn ($payments) => $payments->selectRaw('1')->from('payments')
                    ->whereColumn('payments.order_id', 'orders.id')->whereIn('payments.status', ['pending', 'approved'])));
    }

    public function reserved(int $productId, string $start, string $end, ?int $exceptOrder = null): int
    {
        $current = $peak = 0;
        foreach ($this->reservationEvents([$productId], $start, $end, $exceptOrder)[$productId] ?? [] as $change) {
            $current += $change;
            $peak = max($peak, $current);
        }

        return $peak;
    }

    /** @return array{product_id: int, start_date: string, end_date: string, minimum_available: int, days: list<array{date: string, available: int}>} */
    public function daily(Product $product, string $start, string $end): array
    {
        $events = $this->reservationEvents([$product->id], $start, $end)[$product->id] ?? [];
        $reserved = 0;
        $minimum = $product->stock;
        $days = [];
        for ($date = CarbonImmutable::parse($start); $date->toDateString() <= $end; $date = $date->addDay()) {
            $day = $date->toDateString();
            $reserved += $events[$day] ?? 0;
            $available = max(0, $product->stock - $reserved);
            $minimum = min($minimum, $available);
            $days[] = ['date' => $day, 'available' => $available];
        }

        return ['product_id' => $product->id, 'start_date' => $start, 'end_date' => $end, 'minimum_available' => $minimum, 'days' => $days];
    }

    /**
     * @param  iterable<Product>  $products
     * @return list<int>
     */
    public function availableProductIds(iterable $products, string $start, string $end): array
    {
        $products = collect($products);
        $events = $this->reservationEvents($products->pluck('id')->all(), $start, $end);
        $available = [];
        foreach ($products as $product) {
            $current = $peak = 0;
            foreach ($events[$product->id] ?? [] as $change) {
                $current += $change;
                $peak = max($peak, $current);
            }
            if ($product->stock > $peak) {
                $available[] = $product->id;
            }
        }

        return $available;
    }

    /**
     * @param  list<int>  $productIds
     * @return array<int, array<string, int>>
     */
    private function reservationEvents(array $productIds, string $start, string $end, ?int $exceptOrder = null): array
    {
        $items = $this->reservationQuery()->whereIn('product_id', $productIds)
            ->whereDate('orders.start_date', '<=', $end)->whereDate('orders.end_date', '>=', $start)
            ->when($exceptOrder, fn ($query) => $query->where('orders.id', '!=', $exceptOrder))
            ->get(['product_id', 'orders.start_date', 'orders.end_date', 'quantity']);
        $events = [];
        foreach ($items as $item) {
            $from = max($start, $item->start_date);
            $to = CarbonImmutable::parse(min($end, $item->end_date))->addDay()->toDateString();
            $events[$item->product_id][$from] = ($events[$item->product_id][$from] ?? 0) + $item->quantity;
            $events[$item->product_id][$to] = ($events[$item->product_id][$to] ?? 0) - $item->quantity;
        }
        foreach ($events as &$changes) {
            ksort($changes);
        }

        return $events;
    }
}

<?php

namespace App\Services;

use App\Models\Category;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\Product;
use App\Models\User;
use Carbon\CarbonImmutable;
use Illuminate\Database\Eloquent\Builder;

class DashboardReport
{
    /** @return array{0: CarbonImmutable, 1: CarbonImmutable} */
    public function range(int $days): array
    {
        if (! in_array($days, [7, 30, 90, 365], true)) {
            throw new \InvalidArgumentException('Periode laporan tidak valid.');
        }
        $end = CarbonImmutable::today()->endOfDay();

        return [$end->startOfDay()->subDays($days - 1), $end];
    }

    public function orders(int $days): Builder
    {
        [$from,$until] = $this->range($days);

        return Order::query()->whereBetween('created_at', [$from, $until]);
    }

    /** @return array<string,mixed> */
    public function build(int $days = 30): array
    {
        [$from,$until] = $this->range($days);
        $today = CarbonImmutable::today();
        $current = $this->summary($from, $until);
        $previous = $this->summary($from->subDays($days), $from->subMicrosecond());
        $status = [];
        $palette = ['pending' => '#d1a54b', 'confirmed' => '#4488aa', 'ongoing' => '#438864', 'completed' => '#214f39', 'cancelled' => '#c97970'];
        foreach (Order::STATUSES as $key => $label) {
            $count = $current[$key]['count'] ?? 0;
            $status[] = ['key' => $key, 'label' => $label, 'count' => $count, 'amount' => $current[$key]['amount'] ?? 0,
                'percentage' => $current['total'] ? round($count / $current['total'] * 100, 1) : 0, 'color' => $palette[$key]];
        }
        $reserved = OrderItem::query()->join('orders', 'orders.id', '=', 'order_items.order_id')
            ->whereIn('orders.status', Order::RESERVING_STATUSES)
            ->whereDate('orders.start_date', '<=', $today)->whereDate('orders.end_date', '>=', $today)
            ->selectRaw('product_id, SUM(quantity) as reserved')->groupBy('product_id')->pluck('reserved', 'product_id');
        $inventory = Product::query()->with('category:id,name')->where('is_active', true)
            ->whereHas('category', fn (Builder $query) => $query->where('is_active', true))
            ->get(['id', 'category_id', 'name', 'stock', 'price_per_day', 'image'])->map(function (Product $product) use ($reserved): array {
                $booked = (int) ($reserved[$product->id] ?? 0);

                return ['id' => $product->id, 'name' => $product->name, 'category' => $product->category->name, 'stock' => $product->stock,
                    'reserved' => $booked, 'available' => max(0, $product->stock - $booked), 'price' => $product->price_per_day];
            });
        $capacity = (int) $inventory->sum('stock');
        $occupied = (int) $inventory->sum(fn (array $item): int => min($item['stock'], $item['reserved']));
        $lowStock = $inventory->filter(fn (array $item): bool => $item['available'] <= 2)->sortBy('available')->values();
        $pickups = Order::query()->where('status', 'confirmed')->whereDate('start_date', $today);
        $returns = Order::query()->where('status', 'ongoing')->whereDate('end_date', $today);
        $overdue = Order::query()->where('status', 'ongoing')->whereDate('end_date', '<', $today);
        $latePickups = Order::query()->where('status', 'confirmed')->whereDate('start_date', '<', $today);
        $pending = Order::query()->where('status', 'pending');
        $pendingOld = Order::query()->where('status', 'pending')->where('created_at', '<', now()->subHours(24));
        $latest = $this->orders($days)->with('user:id,name')->withCount('items')->latest('id')->limit(7)->get();
        $topProducts = OrderItem::query()->join('orders', 'orders.id', '=', 'order_items.order_id')
            ->join('products', 'products.id', '=', 'order_items.product_id')
            ->whereBetween('orders.created_at', [$from, $until])->where('orders.status', '!=', 'cancelled')
            ->selectRaw('products.id, products.name, SUM(order_items.quantity) as units, SUM(order_items.quantity * order_items.rental_days) as unit_days, SUM(order_items.subtotal) as amount')
            ->groupBy('products.id', 'products.name')->orderByDesc('units')->limit(5)->get();
        $categoryPerformance = OrderItem::query()->join('orders', 'orders.id', '=', 'order_items.order_id')
            ->whereBetween('orders.created_at', [$from, $until])->where('orders.status', '!=', 'cancelled')
            ->selectRaw('category_name, SUM(quantity) as units, SUM(subtotal) as amount')
            ->groupBy('category_name')->orderByDesc('amount')->limit(5)->get();
        $schedule = [];
        $pickupCounts = Order::query()->where('status', 'confirmed')->whereBetween('start_date', [$today->toDateString(), $today->addDays(6)->toDateString()])
            ->selectRaw('start_date, COUNT(*) as count')->groupBy('start_date')->pluck('count', 'start_date');
        $returnCounts = Order::query()->where('status', 'ongoing')->whereBetween('end_date', [$today->toDateString(), $today->addDays(6)->toDateString()])
            ->selectRaw('end_date, COUNT(*) as count')->groupBy('end_date')->pluck('count', 'end_date');
        for ($i = 0; $i < 7; $i++) {
            $date = $today->addDays($i);
            $schedule[] = ['date' => $date->toDateString(), 'day' => $date->locale('id')->isoFormat('ddd'), 'label' => $date->format('d'),
                'pickups' => (int) ($pickupCounts[$date->toDateString()] ?? 0), 'returns' => (int) ($returnCounts[$date->toDateString()] ?? 0)];
        }
        $upcoming = Order::query()->with('user:id,name')->where(function (Builder $query) use ($today): void {
            $query->where(fn (Builder $query) => $query->where('status', 'confirmed')->whereDate('start_date', '<=', $today->addDays(6)))
                ->orWhere(fn (Builder $query) => $query->where('status', 'ongoing')->whereDate('end_date', '<=', $today->addDays(6)));
        })->orderByRaw('CASE WHEN status = ? THEN end_date ELSE start_date END', ['ongoing'])->limit(6)->get();
        $newCustomers = User::query()->where('role', 'customer')->whereBetween('created_at', [$from, $until])->count();
        $previousCustomers = User::query()->where('role', 'customer')->whereBetween('created_at', [$from->subDays($days), $from->subMicrosecond()])->count();
        $customerCounts = User::query()->selectRaw('role, COUNT(*) as count')->groupBy('role')->pluck('count', 'role');
        $activeCategories = Category::query()->where('is_active', true)->count();
        $productTotal = Product::query()->count();
        $cancelled = $current['cancelled']['count'] ?? 0;
        $completion = $current['total'] ? round(($current['completed']['count'] ?? 0) / $current['total'] * 100, 1) : 0;
        $revenue = $current['completed']['amount'] ?? 0;
        $previousRevenue = $previous['completed']['amount'] ?? 0;
        $metrics = [
            ['label' => 'Nilai pesanan selesai', 'value' => self::rupiah($revenue), 'detail' => __('admin.period_order_note'), 'change' => $this->change($revenue, $previousRevenue), 'icon' => 'banknotes', 'tone' => 'forest'],
            ['label' => 'Pesanan masuk', 'value' => number_format($current['total'], 0, ',', '.'), 'detail' => 'Seluruh status dalam periode', 'change' => $this->change($current['total'], $previous['total']), 'icon' => 'shopping-bag', 'tone' => 'mint'],
            ['label' => 'Pelanggan baru', 'value' => number_format($newCustomers, 0, ',', '.'), 'detail' => __('admin.new_customer_note'), 'change' => $this->change($newCustomers, $previousCustomers), 'icon' => 'user-group', 'tone' => 'sage'],
            ['label' => 'Sewa berlangsung', 'value' => number_format(Order::query()->where('status', 'ongoing')->count(), 0, ',', '.'), 'detail' => __('admin.ongoing_note'), 'change' => null, 'icon' => 'map', 'tone' => 'sand'],
            ['label' => 'Unit tersedia hari ini', 'value' => number_format(max(0, $capacity - $occupied), 0, ',', '.'), 'detail' => 'Dari '.$capacity.' unit produk aktif', 'change' => null, 'icon' => 'cube', 'tone' => 'mint'],
            ['label' => 'Tingkat pembatalan', 'value' => ($current['total'] ? number_format($cancelled / $current['total'] * 100, 1, ',', '.') : '0').'%', 'detail' => $cancelled.' pesanan dibatalkan dalam periode', 'change' => null, 'icon' => 'arrow-uturn-left', 'tone' => 'rose'],
        ];

        return [
            'from' => $from, 'until' => $until, 'days' => $days, 'metrics' => $metrics, 'status' => $status, 'order_count' => $current['total'],
            'has_orders' => Order::query()->exists(), 'generated_at' => now(),
            'revenue' => $revenue, 'order_value' => $current['amount'], 'pipeline' => ($current['pending']['amount'] ?? 0) + ($current['confirmed']['amount'] ?? 0) + ($current['ongoing']['amount'] ?? 0),
            'completion' => $completion, 'average' => $current['total'] ? (int) round($current['amount'] / $current['total']) : 0,
            'chart' => $this->chart($from, $until, $days), 'latest' => $latest, 'top_products' => $topProducts, 'category_performance' => $categoryPerformance,
            'schedule' => $schedule, 'upcoming' => $upcoming, 'pickup_count' => $pickups->count(), 'return_count' => $returns->count(),
            'overdue_count' => $overdue->count(), 'late_pickup_count' => $latePickups->count(), 'pending_count' => $pending->count(), 'old_pending_count' => $pendingOld->count(),
            'low_stock' => $lowStock->take(6), 'low_stock_count' => $lowStock->count(), 'capacity' => $capacity, 'occupied' => $occupied,
            'utilization' => $capacity ? round($occupied / $capacity * 100, 1) : 0, 'inventory' => $inventory, 'product_count' => $productTotal,
            'active_product_count' => $inventory->count(), 'inactive_product_count' => Product::query()->where('is_active', false)->count(),
            'category_count' => Category::query()->count(), 'active_category_count' => $activeCategories,
            'customer_count' => (int) ($customerCounts['customer'] ?? 0), 'staff_count' => (int) ($customerCounts['staff'] ?? 0), 'admin_count' => (int) ($customerCounts['admin'] ?? 0),
            'unit_rental_days' => (int) $topProducts->sum('unit_days'),
        ];
    }

    /** @return array<string,mixed> */
    private function summary(CarbonImmutable $from, CarbonImmutable $until): array
    {
        $result = ['total' => 0, 'amount' => 0];
        $rows = Order::query()->whereBetween('created_at', [$from, $until])->selectRaw('status, COUNT(*) as count, SUM(total_price) as amount')->groupBy('status')->get();
        foreach ($rows as $row) {
            $result[$row->status] = ['count' => (int) $row->count, 'amount' => (int) $row->amount];
            $result['total'] += (int) $row->count;
            $result['amount'] += (int) $row->amount;
        }

        return $result;
    }

    /** @return array<int,array<string,mixed>> */
    private function chart(CarbonImmutable $from, CarbonImmutable $until, int $days): array
    {
        $daily = Order::query()->whereBetween('created_at', [$from, $until])
            ->selectRaw("DATE(created_at) as day, COUNT(*) as count, SUM(CASE WHEN status = 'completed' THEN total_price ELSE 0 END) as revenue")
            ->groupByRaw('DATE(created_at)')->get()->keyBy('day');
        $buckets = [];
        $cursor = $from;
        while ($cursor <= $until) {
            $key = $days > 90 ? $cursor->format('Y-m') : ($days > 30 ? $cursor->startOfWeek()->toDateString() : $cursor->toDateString());
            if (! isset($buckets[$key])) {
                $buckets[$key] = ['label' => $days > 90 ? $cursor->locale('id')->isoFormat('MMM YY') : $cursor->locale('id')->isoFormat('D MMM'), 'count' => 0, 'revenue' => 0];
            }
            $row = $daily->get($cursor->toDateString());
            $buckets[$key]['count'] += (int) ($row?->count ?? 0);
            $buckets[$key]['revenue'] += (int) ($row?->revenue ?? 0);
            $cursor = $cursor->addDay();
        }

        return array_values($buckets);
    }

    private function change(int $current, int $previous): ?float
    {
        return $previous > 0 ? round(($current - $previous) / $previous * 100, 1) : ($current === 0 ? 0.0 : null);
    }

    public static function rupiah(int $value): string
    {
        return 'Rp '.number_format($value, 0, ',', '.');
    }
}

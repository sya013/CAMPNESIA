<?php

namespace App\Services;

use App\Models\Order;
use App\Models\Product;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Gate;
use Illuminate\Validation\ValidationException;

class OrderStatusService
{
    public const TRANSITIONS = [
        'pending' => ['cancelled'], 'confirmed' => ['ongoing', 'cancelled'],
        'ongoing' => ['completed'], 'completed' => [], 'cancelled' => [],
    ];

    public static function availableTransitions(Order $order): array
    {
        $paid = $order->paidAmount();
        $reviewing = $order->payments->contains('status', 'pending');

        return array_values(array_filter(self::TRANSITIONS[$order->status], fn (string $status): bool => ($status !== 'ongoing' || $paid >= $order->total_price)
            && ($status !== 'cancelled' || ($paid === 0 && ! $reviewing))));
    }

    public function change(User $actor, Order $order, string $status): Order
    {
        Gate::forUser($actor)->authorize('changeStatus', $order);

        return DB::transaction(function () use ($order, $status): Order {
            $ids = $order->items()->pluck('product_id')->sort()->values();
            Product::query()->whereIn('id', $ids)->orderBy('id')->lockForUpdate()->get();
            $locked = Order::query()->lockForUpdate()->findOrFail($order->id);
            if ($status === 'ongoing' && $locked->paidAmount() < $locked->total_price) {
                throw ValidationException::withMessages(['status' => 'Pembayaran harus lunas sebelum alat diserahkan.']);
            }
            if ($status === 'cancelled' && ($locked->paidAmount() > 0 || $locked->payments->contains('status', 'pending'))) {
                throw ValidationException::withMessages(['status' => 'Selesaikan verifikasi atau pengembalian dana terlebih dahulu.']);
            }
            if (! in_array($status, self::TRANSITIONS[$locked->status], true)) {
                throw ValidationException::withMessages(['status' => 'Perubahan status ini tidak diizinkan.']);
            }
            $locked->status = $status;
            $locked->save();

            return $locked;
        }, attempts: 3);
    }
}

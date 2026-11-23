<?php

namespace App\Console\Commands;

use App\Models\Order;
use App\Models\Product;
use Illuminate\Console\Attributes\Description;
use Illuminate\Console\Attributes\Signature;
use Illuminate\Console\Command;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Support\Facades\DB;

#[Signature('orders:cancel-unpaid')]
#[Description('Batalkan pesanan belum dibayar setelah masa tenggang batas kirim bukti.')]
class CancelUnpaidOrders extends Command
{
    public function handle(): int
    {
        $hours = filter_var(config('orders.unpaid_cancellation_grace_hours'), FILTER_VALIDATE_INT, ['options' => ['min_range' => 0]]);
        if ($hours === false) {
            $this->error('Masa tenggang pembatalan harus berupa jumlah jam bulat yang tidak negatif.');

            return self::FAILURE;
        }
        $cutoff = now()->subHours($hours);
        $cancelled = 0;
        Order::query()->whereIn('status', ['pending', 'confirmed'])->where('payment_due_at', '<=', $cutoff)
            ->whereDoesntHave('payments', fn (Builder $query) => $query->whereIn('status', ['pending', 'approved']))
            ->chunkById(100, function ($orders) use ($cutoff, &$cancelled): void {
                foreach ($orders as $candidate) {
                    $changed = DB::transaction(function () use ($candidate, $cutoff): bool {
                        $ids = $candidate->items()->pluck('product_id')->sort()->values();
                        Product::query()->whereIn('id', $ids)->orderBy('id')->lockForUpdate()->get();
                        $order = Order::query()->lockForUpdate()->find($candidate->id);
                        if (! $order || ! in_array($order->status, ['pending', 'confirmed'], true)
                            || $order->payment_due_at === null || $order->payment_due_at->gt($cutoff)
                            || $order->payments()->whereIn('status', ['pending', 'approved'])->exists()) {
                            return false;
                        }
                        $order->update(['status' => 'cancelled', 'cancellation_reason' => 'Tenggat pembayaran terlewat']);

                        return true;
                    }, attempts: 3);
                    $cancelled += (int) $changed;
                }
            });
        $this->info('Pesanan dibatalkan: '.$cancelled.'.');

        return self::SUCCESS;
    }
}

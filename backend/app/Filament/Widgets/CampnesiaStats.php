<?php

namespace App\Filament\Widgets;

use App\Models\Order;
use App\Models\Payment;
use App\Models\Product;
use App\Models\User;
use Filament\Widgets\StatsOverviewWidget;
use Filament\Widgets\StatsOverviewWidget\Stat;

class CampnesiaStats extends StatsOverviewWidget
{
    protected function getStats(): array
    {
        return [Stat::make('Pengguna', User::query()->count()), Stat::make('Produk', Product::query()->count()),
            Stat::make('Pesanan', Order::query()->count()),
            Stat::make('Pembayaran diterima', 'Rp '.number_format((int) Payment::query()->where('status', 'approved')->where('is_demo', false)->sum('amount'), 0, ',', '.'))->description('Transfer terverifikasi; simulasi tidak dihitung')];
    }
}

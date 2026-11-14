@php
    $statusColors = ['pending' => 'var(--cb-status-pending)', 'confirmed' => 'var(--cb-accent)', 'ongoing' => 'var(--cb-teal)', 'completed' => 'var(--cb-heading)', 'cancelled' => 'var(--cb-status-cancelled)'];
    $scheduleMax = max(1, max(array_column($r['schedule'], 'pickups')), max(array_column($r['schedule'], 'returns')));
    $revenueMax = max(1, max(array_column($r['chart'], 'revenue')));
    $revenuePoints = [];
    foreach ($r['chart'] as $index => $point) {
        $revenuePoints[] = [90 + $index / max(1, count($r['chart']) - 1) * 510, 185 - $point['revenue'] / $revenueMax * 145];
    }
    $revenueCurve = 'M '.$revenuePoints[0][0].' '.$revenuePoints[0][1];
    for ($index = 1; $index < count($revenuePoints); $index++) {
        [$previousX, $previousY] = $revenuePoints[$index - 1];
        [$currentX, $currentY] = $revenuePoints[$index];
        $middleX = ($previousX + $currentX) / 2;
        $revenueCurve .= " C $middleX $previousY, $middleX $currentY, $currentX $currentY";
    }
@endphp
<div class="cb-grid">
    <section class="cb-summary" aria-labelledby="cb-summary-heading">
        <div class="cb-heading"><h2 id="cb-summary-heading">Ringkasan usaha</h2><a href="{{ $orderUrl }}">Semua pesanan</a></div>
        <div class="cb-summary-cards">
            <article class="cb-balance cb-balance-primary">
                <div class="cb-balance-top"><div><p>Nilai pesanan selesai</p><strong>{{ $money($r['revenue']) }}</strong></div><x-heroicon-o-banknotes aria-hidden="true"/></div>
                <dl><div><dt>Periode</dt><dd>{{ $r['from']->locale('id')->isoFormat('D MMM') }} – {{ $r['until']->locale('id')->isoFormat('D MMM YYYY') }}</dd></div><div><dt>Pesanan selesai</dt><dd>{{ collect($r['status'])->firstWhere('key', 'completed')['count'] }} pesanan</dd></div></dl>
                <div class="cb-balance-footer"><span>Nilai sewa, bukan penerimaan kas</span><x-heroicon-o-check-badge aria-hidden="true"/></div>
            </article>
            <article class="cb-balance">
                <div class="cb-balance-top"><div><p>Pesanan masuk</p><strong>{{ $r['metrics'][1]['value'] }} <small>pesanan</small></strong></div><x-heroicon-o-shopping-bag aria-hidden="true"/></div>
                <dl><div><dt>Pelanggan baru</dt><dd>{{ $r['metrics'][2]['value'] }} pelanggan</dd></div><div><dt>Sewa berlangsung</dt><dd>{{ $r['metrics'][3]['value'] }} pesanan</dd></div></dl>
                <div class="cb-balance-footer"><span>Seluruh status dalam periode</span><x-heroicon-o-calendar-days aria-hidden="true"/></div>
            </article>
        </div>
    </section>

    <section class="cb-latest" aria-labelledby="cb-latest-heading">
        <div class="cb-heading"><h2 id="cb-latest-heading">Pesanan terbaru</h2></div>
        <div class="cb-panel cb-order-list">
            @forelse($r['latest']->take(3) as $order)
                <a class="cb-order" href="{{ $searchOrder($order) }}">
                    <span class="cb-order-icon" aria-hidden="true"><x-heroicon-o-shopping-bag/></span>
                    <span class="cb-order-person"><strong>{{ $order->user?->name ?? 'Pengguna tidak tersedia' }}</strong><time datetime="{{ $order->created_at->toDateString() }}">{{ $order->created_at->locale('id')->isoFormat('D MMM YYYY') }}</time></span>
                    <span class="cb-order-amount"><strong>{{ $money($order->total_price) }}</strong><span>{{ \App\Models\Order::STATUSES[$order->status] }}</span></span>
                </a>
            @empty
                <div class="cb-empty"><x-heroicon-o-inbox aria-hidden="true"/><p>Belum ada pesanan dalam periode ini.</p><a href="{{ $orderUrl }}">Buka daftar pesanan</a></div>
            @endforelse
        </div>
    </section>

    <section class="cb-activity" aria-labelledby="cb-activity-heading">
        <div class="cb-heading"><h2 id="cb-activity-heading">Aktivitas sewa</h2><span>7 hari ke depan</span></div>
        <div class="cb-panel">
            <div class="cb-legend"><span><i class="cb-key cb-key-primary" aria-hidden="true"></i>Pengambilan</span><span><i class="cb-key cb-key-teal" aria-hidden="true"></i>Pengembalian</span></div>
            <svg class="cb-chart" viewBox="0 0 620 235" role="img" aria-label="Jadwal pengambilan dan pengembalian 7 hari ke depan. Angka lengkap tersedia di rincian operasional.">
                @foreach([0, 0.5, 1] as $step)
                    <line x1="48" x2="606" y1="{{ 185 - $step * 145 }}" y2="{{ 185 - $step * 145 }}" class="cb-guide"/>
                    <text x="36" y="{{ 190 - $step * 145 }}" text-anchor="end" class="cb-axis">{{ number_format($scheduleMax * $step, $scheduleMax % 2 && $step === 0.5 ? 1 : 0, ',', '.') }}</text>
                @endforeach
                @foreach($r['schedule'] as $index => $day)
                    <rect x="{{ 66 + $index * 77 }}" y="{{ 185 - $day['pickups'] / $scheduleMax * 145 }}" width="13" height="{{ $day['pickups'] / $scheduleMax * 145 }}" rx="6" class="cb-bar-pickup"><title>{{ $day['day'] }}, {{ $day['label'] }}: {{ $day['pickups'] }} pengambilan</title></rect>
                    <rect x="{{ 86 + $index * 77 }}" y="{{ 185 - $day['returns'] / $scheduleMax * 145 }}" width="13" height="{{ $day['returns'] / $scheduleMax * 145 }}" rx="6" class="cb-bar-return"><title>{{ $day['day'] }}, {{ $day['label'] }}: {{ $day['returns'] }} pengembalian</title></rect>
                    <text x="{{ 82 + $index * 77 }}" y="216" text-anchor="middle" class="cb-axis">{{ $day['day'] }}</text>
                @endforeach
            </svg>
            @if(! array_sum(array_column($r['schedule'], 'pickups')) && ! array_sum(array_column($r['schedule'], 'returns')))<p class="cb-chart-note">Belum ada pengambilan atau pengembalian terjadwal.</p>@endif
        </div>
    </section>

    <section class="cb-status" aria-labelledby="cb-status-heading">
        <div class="cb-heading"><h2 id="cb-status-heading">Komposisi pesanan</h2></div>
        <div class="cb-panel cb-status-panel">
            <svg class="cb-donut" viewBox="0 0 220 220" role="img" aria-label="Komposisi {{ $r['order_count'] }} pesanan menurut status. Jumlah dan persentase tersedia di bawah grafik.">
                <circle cx="110" cy="110" r="78" class="cb-donut-track"/>
                @php $statusOffset = 0; @endphp
                @foreach($r['status'] as $status)
                    @if($status['count'] && $r['order_count'])
                        @php $share = $status['count'] / $r['order_count'] * 100; @endphp
                        <circle cx="110" cy="110" r="78" pathLength="100" fill="none" stroke="{{ $statusColors[$status['key']] }}" stroke-width="28" stroke-dasharray="{{ $share }} 100" stroke-dashoffset="{{ -$statusOffset }}" transform="rotate(-90 110 110)"><title>{{ $status['label'] }}: {{ $status['count'] }} pesanan ({{ $status['percentage'] }}%)</title></circle>
                        @php $statusOffset += $share; @endphp
                    @endif
                @endforeach
                <text x="110" y="108" text-anchor="middle" class="cb-donut-total">{{ $r['order_count'] }}</text><text x="110" y="131" text-anchor="middle" class="cb-axis">pesanan</text>
            </svg>
            <ul class="cb-status-legend">
                @foreach($r['status'] as $status)
                    <li><a href="{{ $periodStatusUrl($status['key']) }}"><i class="cb-key" style="background:{{ $statusColors[$status['key']] }}" aria-hidden="true"></i><span>{{ $status['label'] }}</span><strong>{{ $status['count'] }} <small>({{ $status['percentage'] }}%)</small></strong></a></li>
                @endforeach
            </ul>
        </div>
    </section>

    <section class="cb-quick" aria-labelledby="cb-quick-heading">
        <div class="cb-heading"><h2 id="cb-quick-heading">Operasional hari ini</h2></div>
        <div class="cb-panel cb-quick-panel">
            <div class="cb-quick-links">
                <a href="{{ $pickupUrl }}"><span><x-heroicon-o-arrow-up-tray aria-hidden="true"/></span><strong>{{ $r['pickup_count'] }}</strong><small>Diambil</small></a>
                <a href="{{ $returnUrl }}"><span><x-heroicon-o-arrow-down-tray aria-hidden="true"/></span><strong>{{ $r['return_count'] }}</strong><small>Kembali</small></a>
                <a href="{{ $overdueUrl }}"><span><x-heroicon-o-exclamation-triangle aria-hidden="true"/></span><strong>{{ $r['overdue_count'] }}</strong><small>Terlambat</small></a>
            </div>
            <a class="cb-primary-action" href="{{ $statusUrl('pending') }}">Periksa {{ $r['pending_count'] }} pesanan menunggu<x-heroicon-o-arrow-right aria-hidden="true"/></a>
            <p class="cb-chart-note">{{ $r['old_pending_count'] }} pesanan menunggu lebih dari 24 jam</p>
        </div>
    </section>

    <section class="cb-revenue" aria-labelledby="cb-revenue-heading">
        <div class="cb-heading"><h2 id="cb-revenue-heading">Tren nilai sewa selesai</h2><span>{{ $r['days'] }} hari terakhir</span></div>
        <div class="cb-panel">
            @if($r['order_count'])
                <svg class="cb-chart" viewBox="0 0 640 235" role="img" aria-label="Nilai pesanan selesai, skala 0 sampai {{ $money($revenueMax) }}. Detail angka grafik tersedia di laporan lengkap.">
                    @foreach([0, 0.5, 1] as $step)
                        <line x1="90" x2="600" y1="{{ 185 - $step * 145 }}" y2="{{ 185 - $step * 145 }}" class="cb-guide"/>
                        <text x="78" y="{{ 190 - $step * 145 }}" text-anchor="end" class="cb-axis">{{ $money((int) ($revenueMax * $step)) }}</text>
                    @endforeach
                    <path d="{{ $revenueCurve }} L 600 185 L 90 185 Z" class="cb-line-area"/>
                    <path d="{{ $revenueCurve }}" class="cb-line"/>
                    @foreach($r['chart'] as $index => $point)
                        @php [$pointX, $pointY] = $revenuePoints[$index]; @endphp
                        <circle cx="{{ $pointX }}" cy="{{ $pointY }}" r="3" class="cb-point"><title>{{ $point['label'] }}: {{ $money($point['revenue']) }}</title></circle>
                        @if($loop->first || $loop->last || $index % max(1, (int) ceil(count($r['chart']) / 4)) === 0)<text x="{{ $pointX }}" y="216" text-anchor="{{ $loop->first ? 'start' : ($loop->last ? 'end' : 'middle') }}" class="cb-axis">{{ $point['label'] }}</text>@endif
                    @endforeach
                </svg>
            @else
                <div class="cb-empty cb-empty-chart"><x-heroicon-o-chart-bar aria-hidden="true"/><p>Belum ada pesanan dalam periode ini.</p><span>Grafik nilai sewa akan terisi setelah ada transaksi.</span></div>
            @endif
            <p class="cb-chart-note">Berdasarkan tanggal pesanan dibuat; hanya status selesai.</p>
        </div>
    </section>
</div>

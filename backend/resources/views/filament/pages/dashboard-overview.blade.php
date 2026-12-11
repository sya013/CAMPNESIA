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
@php
    $summaryCards = [
        ['metric' => $r['metrics'][0], 'icon' => 'banknotes', 'url' => $periodStatusUrl('completed'), 'note' => 'Pesanan selesai dalam periode'],
        ['metric' => $r['metrics'][1], 'icon' => 'shopping-bag', 'url' => $filteredOrders(['created' => ['from' => $r['from']->toDateString(), 'until' => $r['until']->toDateString()]]), 'note' => 'Seluruh status dalam periode'],
        ['metric' => $r['metrics'][3], 'icon' => 'arrow-path', 'url' => $statusUrl('ongoing'), 'note' => 'Pesanan aktif, seluruh periode'],
        ['metric' => $r['metrics'][4], 'icon' => 'archive-box', 'url' => \App\Filament\Pages\ProductStock::getUrl(), 'note' => 'Dari '.$r['capacity'].' unit produk aktif'],
    ];
@endphp
<section class="cb-summary" aria-labelledby="cb-summary-heading">
    <h2 id="cb-summary-heading" class="cn-visually-hidden">Ringkasan usaha</h2>
    <div class="cb-kpi-grid">
        @foreach($summaryCards as $card)
            <a class="cb-kpi" href="{{ $card['url'] }}">
                <div class="cb-kpi-top"><span>{{ $card['metric']['label'] }}</span><span class="cb-kpi-icon"><x-dynamic-component :component="'heroicon-o-'.$card['icon']" aria-hidden="true"/></span></div>
                <strong class="cb-kpi-value">{{ $card['metric']['value'] }}</strong>
                <span class="cb-kpi-note">{{ $card['note'] }}</span>
                @if($loop->index < 2 && $card['metric']['change'] !== null)
                    <span class="cb-kpi-comparison"><span class="cb-change">{{ $card['metric']['change'] > 0 ? '+' : '' }}{{ number_format($card['metric']['change'], 1, ',', '.') }}%</span> vs periode sebelumnya</span>
                @endif
            </a>
        @endforeach
    </div>
</section>
<div class="cb-grid">
    <section class="cb-revenue" aria-labelledby="cb-revenue-heading">
        <div class="cb-heading"><h2 id="cb-revenue-heading">Tren nilai sewa selesai</h2><span>{{ $r['days'] }} hari terakhir</span></div>
        <div class="cb-panel">
            @if($r['revenue'] > 0)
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
                <div class="cb-empty cb-empty-chart"><x-heroicon-o-chart-bar aria-hidden="true"/><p>Belum ada nilai sewa dari pesanan selesai.</p><span>Grafik akan terisi setelah ada pesanan selesai dalam periode ini.</span></div>
            @endif
            <p class="cb-chart-note">Berdasarkan tanggal pesanan dibuat; hanya status selesai.</p>
        </div>
    </section>
    <section class="cb-quick" aria-labelledby="cb-quick-heading">
        <div class="cb-heading"><h2 id="cb-quick-heading">Operasional hari ini</h2><span>{{ today()->locale('id')->isoFormat('D MMM') }}</span></div>
        <div class="cb-panel cb-quick-panel">
            <p class="cb-section-note">Prioritas pengambilan dan pengembalian alat.</p>
            <div class="cb-quick-links">
                <a href="{{ $pickupUrl }}"><span><x-heroicon-o-arrow-up-tray aria-hidden="true"/></span><div><strong>Pengambilan</strong><small>Terjadwal hari ini</small></div><b>{{ $r['pickup_count'] }}</b></a>
                <a href="{{ $returnUrl }}"><span><x-heroicon-o-arrow-down-tray aria-hidden="true"/></span><div><strong>Pengembalian</strong><small>Jatuh tempo hari ini</small></div><b>{{ $r['return_count'] }}</b></a>
                <a href="{{ $overdueUrl }}" class="cb-overdue"><span><x-heroicon-o-exclamation-triangle aria-hidden="true"/></span><div><strong>Terlambat kembali</strong><small>Melewati tanggal sewa</small></div><b>{{ $r['overdue_count'] }}</b></a>
            </div>
            <a class="cb-primary-action" href="{{ $statusUrl('pending') }}">Periksa {{ $r['pending_count'] }} pesanan menunggu</a>
            <p class="cb-chart-note">{{ $r['old_pending_count'] }} pesanan menunggu lebih dari 24 jam.</p>
        </div>
    </section>
    <section class="cb-latest" aria-labelledby="cb-latest-heading">
        <div class="cb-heading"><div><h2 id="cb-latest-heading">Pesanan terbaru</h2><p class="cb-section-note">Lima pesanan terakhir dalam periode yang dipilih.</p></div><a href="{{ $orderUrl }}">Semua pesanan</a></div>
        <div class="cb-panel cb-order-list">
            <div class="cn-table-scroll" role="region" aria-label="Pesanan terbaru" tabindex="0">
                <table class="cn-table cb-orders-table">
                    <thead><tr><th scope="col">Nomor pesanan</th><th scope="col">Pelanggan</th><th scope="col">Tanggal dibuat</th><th scope="col">Status pesanan</th><th scope="col" class="cn-number">Total sewa</th></tr></thead>
                    <tbody>
                        @forelse($r['latest']->take(5) as $order)
                            <tr><td><a class="cb-order-number" href="{{ $searchOrder($order) }}">{{ $order->order_number }}</a></td><td>{{ $order->user?->name ?? 'Pengguna tidak tersedia' }}</td><td><time datetime="{{ $order->created_at->toDateString() }}">{{ $order->created_at->locale('id')->isoFormat('D MMM YYYY') }}</time></td><td><span class="cb-order-status cb-order-status-{{ $order->status }}">{{ \App\Models\Order::STATUSES[$order->status] }}</span></td><td class="cn-number">{{ $money($order->total_price) }}</td></tr>
                        @empty
                            <tr><td colspan="5" class="cn-empty-cell"><strong>Belum ada pesanan dalam periode ini.</strong><p>Ubah periode laporan atau buka daftar pesanan untuk melihat transaksi lainnya.</p><a class="cn-link" href="{{ $orderUrl }}">Buka daftar pesanan</a></td></tr>
                        @endforelse
                    </tbody>
                </table>
            </div>
        </div>
    </section>
    <section class="cb-activity" aria-labelledby="cb-activity-heading">
        <div class="cb-heading"><h2 id="cb-activity-heading">Aktivitas sewa</h2><span>7 hari ke depan</span></div>
        <div class="cb-panel">
            <div class="cb-legend"><span><i class="cb-key cb-key-primary" aria-hidden="true"></i>Pengambilan</span><span><i class="cb-key cb-key-teal" aria-hidden="true"></i>Pengembalian</span></div>
            <div class="cb-activity-chart" x-data="{ activeDay: null }" x-on:mouseleave="activeDay = null" x-on:keydown.escape="activeDay = null" x-on:click.outside="activeDay = null">
            <svg class="cb-chart" viewBox="0 0 620 235" role="group" aria-label="Jadwal pengambilan dan pengembalian 7 hari ke depan. Arahkan kursor, fokuskan, atau ketuk batang untuk melihat rincian.">
                @foreach([0, 0.5, 1] as $step)
                    <line x1="48" x2="606" y1="{{ 185 - $step * 145 }}" y2="{{ 185 - $step * 145 }}" class="cb-guide"/>
                    <text x="36" y="{{ 190 - $step * 145 }}" text-anchor="end" class="cb-axis">{{ number_format($scheduleMax * $step, $scheduleMax % 2 && $step === 0.5 ? 1 : 0, ',', '.') }}</text>
                @endforeach
                @foreach($r['schedule'] as $index => $day)
                    @php $activityDate = \Carbon\CarbonImmutable::parse($day['date'])->locale('id')->isoFormat('dddd, D MMMM YYYY'); @endphp
                    <g class="cb-activity-day" tabindex="0" role="group" aria-label="{{ $activityDate }}: {{ $day['pickups'] }} pesanan pengambilan, {{ $day['returns'] }} pesanan pengembalian" x-on:mouseenter="activeDay = {{ $index }}" x-on:focus="activeDay = {{ $index }}" x-on:blur="activeDay = null" x-on:click="activeDay = {{ $index }}">
                    <rect x="{{ 55 + $index * 77 }}" y="30" width="56" height="163" fill="transparent"/>
                    <rect x="{{ 66 + $index * 77 }}" y="{{ 185 - $day['pickups'] / $scheduleMax * 145 }}" width="13" height="{{ $day['pickups'] / $scheduleMax * 145 }}" rx="6" class="cb-bar-pickup"><title>{{ $day['day'] }}, {{ $day['label'] }}: {{ $day['pickups'] }} pengambilan</title></rect>
                    <rect x="{{ 86 + $index * 77 }}" y="{{ 185 - $day['returns'] / $scheduleMax * 145 }}" width="13" height="{{ $day['returns'] / $scheduleMax * 145 }}" rx="6" class="cb-bar-return"><title>{{ $day['day'] }}, {{ $day['label'] }}: {{ $day['returns'] }} pengembalian</title></rect>
                    <text x="{{ 82 + $index * 77 }}" y="216" text-anchor="middle" class="cb-axis">{{ $day['day'] }}</text>
                    </g>
                @endforeach
            </svg>
            @foreach($r['schedule'] as $index => $day)
                <div class="cb-activity-tooltip" role="tooltip" x-show="activeDay === {{ $index }}" style="display: none; left: {{ max(22, min(78, (82 + $index * 77) / 620 * 100)) }}%">
                    <strong>{{ \Carbon\CarbonImmutable::parse($day['date'])->locale('id')->isoFormat('dddd, D MMMM YYYY') }}</strong>
                    <span><i class="cb-key cb-key-primary" aria-hidden="true"></i>Pengambilan <b>{{ $day['pickups'] }} pesanan</b></span>
                    <span><i class="cb-key cb-key-teal" aria-hidden="true"></i>Pengembalian <b>{{ $day['returns'] }} pesanan</b></span>
                </div>
            @endforeach
            </div>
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

</div>

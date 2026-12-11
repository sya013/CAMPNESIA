<?php

namespace Tests\Feature;

use App\Filament\Pages\Dashboard;
use App\Filament\Resources\Orders\Pages\ManageOrders;
use App\Models\Category;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\Payment;
use App\Models\Product;
use App\Models\User;
use App\Services\DashboardReport;
use Carbon\CarbonImmutable;
use Filament\Facades\Filament;
use Illuminate\Database\QueryException;
use Illuminate\Foundation\Testing\LazilyRefreshDatabase;
use Livewire\Livewire;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class DashboardTest extends TestCase
{
    use LazilyRefreshDatabase;

    private function clock(): void
    {
        $this->travelTo(CarbonImmutable::parse('2026-11-10 14:00:00', 'Asia/Jakarta'));
    }

    private function administrator(): User
    {
        $admin = User::factory()->create(['role' => 'admin']);
        $this->actingAs($admin);
        Filament::setCurrentPanel(Filament::getPanel('admin'));

        return $admin;
    }

    public function test_empty_dashboard_has_honest_zero_values_without_division_errors(): void
    {
        $this->clock();
        $this->administrator();

        $report = app(DashboardReport::class)->build(30);

        $this->assertSame(0, $report['order_count']);
        $this->assertSame(0, $report['revenue']);
        $this->assertSame(0, $report['capacity']);
        $this->assertSame(0, $report['utilization']);
        $this->assertCount(30, $report['chart']);
        $this->get('/admin')->assertOk()->assertSee('Belum ada pesanan dalam periode ini')->assertSee('Agenda masih kosong')->assertSee('Ekspor CSV');
    }

    public function test_selected_period_and_status_control_financial_totals_and_comparison(): void
    {
        $this->clock();
        $this->administrator();
        Order::factory()->create(['status' => 'completed', 'total_price' => 150000, 'created_at' => '2026-11-10 10:00:00']);
        Order::factory()->create(['status' => 'pending', 'total_price' => 50000, 'created_at' => '2026-11-04 00:00:00']);
        Order::factory()->create(['status' => 'cancelled', 'total_price' => 40000, 'created_at' => '2026-11-06 10:00:00']);
        Order::factory()->create(['status' => 'completed', 'total_price' => 100000, 'created_at' => '2026-11-03 23:59:59']);
        Order::factory()->create(['status' => 'completed', 'total_price' => 900000, 'created_at' => '2026-10-01 10:00:00']);

        $report = app(DashboardReport::class)->build(7);

        $this->assertSame(3, $report['order_count']);
        $this->assertSame(150000, $report['revenue']);
        $this->assertSame(240000, $report['order_value']);
        $this->assertSame(50000, $report['pipeline']);
        $this->assertSame(80000, $report['average']);
        $this->assertSame(50.0, $report['metrics'][0]['change']);
        $this->assertSame(3, array_sum(array_column($report['chart'], 'count')));
        $this->assertSame(150000, array_sum(array_column($report['chart'], 'revenue')));
        $this->assertSame(33.3, $report['completion']);
    }

    public function test_inventory_counts_only_active_catalog_and_reservations_for_today(): void
    {
        $this->clock();
        $active = Product::factory()->create(['stock' => 5]);
        Product::factory()->create(['stock' => 20, 'is_active' => false]);
        $inactiveCategory = Category::factory()->create(['is_active' => false]);
        Product::factory()->for($inactiveCategory)->create(['stock' => 50]);
        $todayOrder = Order::factory()->create(['start_date' => '2026-11-10', 'end_date' => '2026-11-11', 'status' => 'pending']);
        OrderItem::factory()->for($todayOrder)->for($active)->create(['quantity' => 3]);
        $futureOrder = Order::factory()->create(['start_date' => '2026-11-12', 'end_date' => '2026-11-13']);
        OrderItem::factory()->for($futureOrder)->for($active)->create(['quantity' => 2]);
        $cancelled = Order::factory()->create(['start_date' => '2026-11-10', 'end_date' => '2026-11-10', 'status' => 'cancelled']);
        OrderItem::factory()->for($cancelled)->for($active)->create(['quantity' => 1]);

        $report = app(DashboardReport::class)->build();

        $this->assertSame(5, $report['capacity']);
        $this->assertSame(3, $report['occupied']);
        $this->assertSame(60.0, $report['utilization']);
        $this->assertSame(2, $report['low_stock']->first()['available']);
        $this->assertSame(1, $report['active_product_count']);
        $this->assertSame(3, $report['product_count']);
    }

    public static function stockReservationCases(): array
    {
        return [
            'expired without proof' => ['pending', 'expired', null, 5],
            'expired rejected proof' => ['pending', 'expired', 'rejected', 5],
            'expired proof under review' => ['pending', 'expired', 'pending', 2],
            'expired approved payment' => ['pending', 'expired', 'approved', 2],
            'deadline in future' => ['pending', 'future', null, 2],
            'at deadline' => ['pending', 'now', null, 2],
            'legacy without deadline' => ['pending', null, null, 2],
            'confirmed after deadline' => ['confirmed', 'expired', null, 2],
            'ongoing after deadline' => ['ongoing', 'expired', null, 2],
        ];
    }

    #[DataProvider('stockReservationCases')]
    public function test_dashboard_stock_matches_api_reservations(string $status, ?string $deadline, ?string $paymentStatus, int $available): void
    {
        $this->clock();
        $product = Product::factory()->create(['stock' => 5]);
        $order = Order::factory()->create([
            'status' => $status,
            'start_date' => today(),
            'end_date' => today()->addDay(),
            'payment_due_at' => match ($deadline) {
                'expired' => now()->subMinute(),
                'future' => now()->addMinute(),
                'now' => now(),
                default => null,
            },
        ]);
        OrderItem::factory()->for($order)->for($product)->create(['quantity' => 3]);
        if ($paymentStatus !== null) {
            Payment::factory()->for($order)->create(['status' => $paymentStatus]);
        }

        $report = app(DashboardReport::class)->build();

        $this->assertSame(5, $report['capacity']);
        $this->assertSame(5 - $available, $report['occupied']);
        $this->assertCount($available <= 2 ? 1 : 0, $report['low_stock']);
        $this->getJson('/api/v1/products/'.$product->id.'/availability?'.http_build_query([
            'start_date' => today()->toDateString(),
            'end_date' => today()->toDateString(),
        ]))->assertOk()->assertJsonPath('data.minimum_available', $available);
    }

    public function test_operational_counts_and_agenda_follow_dates_and_status(): void
    {
        $this->clock();
        Order::factory()->create(['status' => 'confirmed', 'start_date' => '2026-11-10', 'end_date' => '2026-11-12']);
        Order::factory()->create(['status' => 'confirmed', 'start_date' => '2026-11-09', 'end_date' => '2026-11-12']);
        Order::factory()->create(['status' => 'ongoing', 'start_date' => '2026-11-08', 'end_date' => '2026-11-10']);
        Order::factory()->create(['status' => 'ongoing', 'start_date' => '2026-11-07', 'end_date' => '2026-11-09']);
        Order::factory()->create(['status' => 'pending', 'created_at' => '2026-11-09 13:59:00']);
        Order::factory()->create(['status' => 'confirmed', 'start_date' => '2026-11-16', 'end_date' => '2026-11-18']);
        Order::factory()->create(['status' => 'confirmed', 'start_date' => '2026-11-17', 'end_date' => '2026-11-18']);

        $report = app(DashboardReport::class)->build();

        $this->assertSame(1, $report['pickup_count']);
        $this->assertSame(1, $report['return_count']);
        $this->assertSame(1, $report['overdue_count']);
        $this->assertSame(1, $report['late_pickup_count']);
        $this->assertSame(1, $report['old_pending_count']);
        $this->assertSame(1, $report['schedule'][0]['pickups']);
        $this->assertSame(1, $report['schedule'][0]['returns']);
        $this->assertSame(1, $report['schedule'][6]['pickups']);
        $this->assertCount(5, $report['upcoming']);
    }

    public function test_product_rankings_exclude_cancelled_and_out_of_period_orders(): void
    {
        $this->clock();
        $product = Product::factory()->create();
        $valid = Order::factory()->create(['status' => 'completed']);
        OrderItem::factory()->for($product)->for($valid)->create(['quantity' => 2, 'rental_days' => 3, 'subtotal' => 300000, 'category_name' => 'Tenda']);
        $cancelled = Order::factory()->create(['status' => 'cancelled']);
        OrderItem::factory()->for($product)->for($cancelled)->create(['quantity' => 50, 'subtotal' => 5000000]);
        $old = Order::factory()->create(['status' => 'completed', 'created_at' => '2026-09-01']);
        OrderItem::factory()->for($product)->for($old)->create(['quantity' => 20, 'subtotal' => 2000000]);

        $report = app(DashboardReport::class)->build(7);

        $this->assertCount(1, $report['top_products']);
        $this->assertSame(2, (int) $report['top_products']->first()->units);
        $this->assertSame(6, (int) $report['top_products']->first()->unit_days);
        $this->assertSame(300000, (int) $report['category_performance']->first()->amount);
        $this->assertSame('Tenda', $report['category_performance']->first()->category_name);
    }

    public function test_customer_metric_excludes_admin_registrations(): void
    {
        $this->clock();
        User::factory()->create(['role' => 'customer']);
        User::factory()->create(['role' => 'customer', 'created_at' => '2026-08-01']);
        User::factory()->create(['role' => 'admin']);
        User::factory()->create(['role' => 'admin']);

        $report = app(DashboardReport::class)->build(7);

        $this->assertSame('1', $report['metrics'][2]['value']);
        $this->assertSame(2, $report['customer_count']);
        $this->assertSame(2, $report['admin_count']);
    }

    public function test_period_filter_updates_metrics_and_rejects_unexpected_values(): void
    {
        $this->clock();
        $this->administrator();
        Order::factory()->create(['status' => 'completed', 'total_price' => 987000, 'created_at' => '2026-10-20']);

        Livewire::test(Dashboard::class)->assertSee('Rp 987.000')->set('period', '7')->assertSee('4 Nov 2026')->assertDontSee('Rp 987.000');
        Livewire::test(Dashboard::class)->set('period', '999')->assertHasErrors(['period']);
    }

    public function test_admin_dashboard_includes_user_management_and_operational_sections(): void
    {
        $this->clock();
        $this->actingAs(User::factory()->create(['role' => 'admin']));

        $this->get('/admin')->assertOk()->assertSee('Agenda 7 hari ke depan')->assertSee('Administrator')->assertSee('Kelola pengguna')->assertDontSee('Staf operasional');
    }

    public function test_order_names_are_escaped_in_dashboard_html(): void
    {
        $this->clock();
        $this->administrator();
        $customer = User::factory()->create(['name' => '<script>alert("xss")</script>']);
        Order::factory()->for($customer)->create();

        $this->get('/admin')->assertOk()->assertSee($customer->name)->assertDontSee($customer->name, escape: false);
    }

    public function test_csv_export_uses_selected_period_and_neutralizes_spreadsheet_formulas(): void
    {
        $this->clock();
        $this->administrator();
        $customer = User::factory()->create(['name' => '=HYPERLINK("bad")']);
        Order::factory()->for($customer)->create(['order_number' => 'CMP-20261110-CSV01', 'notes' => '@SUM(1+1)', 'total_price' => 123000]);
        Order::factory()->create(['order_number' => 'CMP-20261001-OLD01', 'created_at' => '2026-10-01']);

        $component = Livewire::test(Dashboard::class)->set('period', '7')->call('exportCsv')->assertFileDownloaded('campnesia-pesanan-7hari-20261110.csv');

        $csv = base64_decode($component->effects['download']['content']);
        $this->assertStringContainsString('CMP-20261110-CSV01', $csv);
        $this->assertStringNotContainsString('CMP-20261001-OLD01', $csv);
        $this->assertStringContainsString("'=HYPERLINK", $csv);
        $this->assertStringContainsString("'@SUM", $csv);
        $this->assertStringContainsString('123000', $csv);
    }

    public function test_yearly_chart_groups_months_and_keeps_correct_totals(): void
    {
        $this->clock();
        Order::factory()->create(['status' => 'completed', 'total_price' => 123000]);

        $report = app(DashboardReport::class)->build(365);

        $this->assertCount(13, $report['chart']);
        $this->assertSame(123000, array_sum(array_column($report['chart'], 'revenue')));
    }

    public function test_dashboard_status_link_filters_created_period_in_order_table(): void
    {
        $this->clock();
        $this->administrator();
        $selected = Order::factory()->create(['status' => 'pending', 'created_at' => '2026-11-10']);
        $old = Order::factory()->create(['status' => 'pending', 'created_at' => '2026-10-01']);
        $otherStatus = Order::factory()->create(['status' => 'completed']);

        Livewire::withQueryParams(['filters' => [
            'status' => ['value' => 'pending'],
            'created' => ['from' => '2026-11-04', 'until' => '2026-11-10'],
        ]])->test(ManageOrders::class)
            ->assertCanSeeTableRecords([$selected])->assertCanNotSeeTableRecords([$old, $otherStatus]);
    }

    public function test_return_date_filter_shows_only_the_selected_day(): void
    {
        $this->clock();
        $this->administrator();
        $selected = Order::factory()->create(['status' => 'ongoing', 'end_date' => '2026-11-10']);
        $future = Order::factory()->create(['status' => 'ongoing', 'end_date' => '2026-11-11']);

        Livewire::test(ManageOrders::class)
            ->filterTable('returns', ['from' => '2026-11-10', 'until' => '2026-11-10'])
            ->assertCanSeeTableRecords([$selected])->assertCanNotSeeTableRecords([$future]);
    }

    public function test_customer_cannot_mount_dashboard_component_or_export(): void
    {
        $this->clock();
        $this->actingAs(User::factory()->create(['role' => 'customer']));

        Livewire::test(Dashboard::class)->assertForbidden();
    }

    public function test_admin_can_export_operational_orders_without_changing_them(): void
    {
        $this->clock();
        $this->actingAs(User::factory()->create(['role' => 'admin']));
        Filament::setCurrentPanel(Filament::getPanel('admin'));
        Order::factory()->create(['status' => 'pending']);

        Livewire::test(Dashboard::class)->call('exportCsv')->assertFileDownloaded();

        $this->assertDatabaseCount('orders', 1);
        $this->assertDatabaseHas('orders', ['status' => 'pending']);
    }

    public function test_report_connection_failure_shows_retry_and_recovers_without_sql_details(): void
    {
        $this->clock();
        $this->administrator();
        $validReport = app(DashboardReport::class)->build();
        $exception = new QueryException('mysql', 'sensitive query', [], new \PDOException('connection refused'));
        $this->mock(DashboardReport::class, function ($mock) use ($validReport, $exception): void {
            $mock->shouldReceive('build')->once()->andThrow($exception);
            $mock->shouldReceive('build')->once()->andReturn($validReport);
        });

        Livewire::test(Dashboard::class)
            ->assertSee('Laporan belum dapat dimuat')->assertSee('Coba lagi')->assertDontSee('sensitive query')
            ->call('refreshReport')->assertSee('Jadwal terdekat')->assertDontSee('Laporan belum dapat dimuat');
    }

    public function test_filtered_empty_message_differs_from_first_use_and_period_can_be_reset(): void
    {
        $this->clock();
        $this->administrator();
        Order::factory()->create(['created_at' => '2026-09-01']);

        Livewire::test(Dashboard::class)->set('period', '7')
            ->assertSee('Data pesanan tersedia pada tanggal lain.')
            ->assertDontSee('Belum ada transaksi penyewaan.')
            ->call('resetPeriod')->assertSet('period', '365')->assertDontSee('Data pesanan tersedia pada tanggal lain.');
    }

    public function test_dashboard_overview_precedes_the_expandable_operational_report(): void
    {
        $this->clock();
        $this->administrator();
        Order::factory()->create(['status' => 'completed', 'total_price' => 150000]);
        Order::factory()->create(['status' => 'confirmed', 'start_date' => today(), 'end_date' => today()->addDay()]);

        $response = $this->get('/admin');

        $response->assertOk()->assertSeeInOrder(['Sewa hari ini', 'Ringkasan usaha', 'Tren nilai sewa selesai', 'Operasional hari ini', 'Pesanan terbaru', 'Aktivitas sewa', 'Komposisi pesanan', 'Jadwal operasional dan laporan lengkap', 'Jadwal terdekat', 'Kesiapan alat']);
        $response->assertSee('Rp 150.000')->assertSee('Selesai: 1 pesanan (50%)')->assertSee('Dikonfirmasi: 1 pesanan (50%)');
        $response->assertSee('cb-bar-pickup')->assertSee('cb-line')->assertSee('cb-donut');
        $response->assertDontSee('<details class="cn-analysis"', false);
        $response->assertDontSee('RUANG OPERASIONAL ANDA')->assertDontSee('Data langsung')->assertDontSee('RENTAL &amp; ADVENTURE', false);
        $response->assertSee('Memuat laporan penyewaan.')->assertSee('Koneksi terputus.');
    }

    public function test_export_database_failure_shows_actionable_error_and_no_download(): void
    {
        $this->clock();
        $this->administrator();
        $validReport = app(DashboardReport::class)->build();
        $exception = new QueryException('mysql', 'sensitive export query', [], new \PDOException('connection refused'));
        $this->mock(DashboardReport::class, function ($mock) use ($validReport, $exception): void {
            $mock->shouldReceive('build')->andReturn($validReport);
            $mock->shouldReceive('orders')->once()->andThrow($exception);
        });

        Livewire::test(Dashboard::class)->call('exportCsv')->assertNoFileDownloaded()
            ->assertSee('Ekspor belum berhasil.')->assertDontSee('sensitive export query');
    }

    public function test_global_search_returns_existing_resource_records_with_working_list_urls(): void
    {
        $this->administrator();
        $product = Product::factory()->create(['name' => 'Searchable camping tent']);

        $results = Filament::getGlobalSearchProvider()->getResults('Searchable camping tent')->getCategories();

        $this->assertTrue($results->has('Produk'));
        $match = $results->get('Produk')->first();
        $this->assertSame($product->name, $match->title);
        $this->assertStringContainsString('/admin/products?search=', $match->url);
        $this->get($match->url)->assertOk();
    }

    public function test_admin_global_search_includes_user_management(): void
    {
        $this->actingAs(User::factory()->create(['role' => 'admin']));
        Filament::setCurrentPanel(Filament::getPanel('admin'));
        User::factory()->create(['name' => 'SearchOnlyCustomer']);

        $results = Filament::getGlobalSearchProvider()->getResults('SearchOnlyCustomer')->getCategories();

        $this->assertTrue($results->has('Pengguna'));
    }
}

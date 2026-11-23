<?php

namespace Tests\Feature;

use App\Filament\Pages\Dashboard;
use App\Filament\Pages\Favorites;
use App\Filament\Pages\Inbox;
use App\Filament\Pages\Invoices;
use App\Filament\Pages\PaymentSettings;
use App\Filament\Pages\ProductStock;
use App\Filament\Resources\Products\ProductResource;
use App\Models\BusinessSetting;
use App\Models\Favorite;
use App\Models\InternalMessage;
use App\Models\MailboxEntry;
use App\Models\Order;
use App\Models\Product;
use App\Models\User;
use Filament\Facades\Filament;
use Filament\Tables\Contracts\HasTable;
use Illuminate\Database\ConnectionResolverInterface;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\QueryException;
use Illuminate\Foundation\Testing\LazilyRefreshDatabase;
use Livewire\Livewire;
use Mockery;
use Tests\TestCase;

class WorkspacePresentationTest extends TestCase
{
    use LazilyRefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->actingAs(User::factory()->create(['role' => 'admin']));
        Filament::setCurrentPanel(Filament::getPanel('admin'));
    }

    public function test_custom_lists_use_filament_and_favorites_offer_products_when_empty(): void
    {
        foreach ([Favorites::class, Inbox::class, ProductStock::class, Invoices::class] as $page) {
            $component = Livewire::test($page)->assertSee('cn-resource-table')->assertSee('Memproses perubahan')->assertSee('Koneksi terputus');
            $this->assertInstanceOf(HasTable::class, $component->instance());
            $this->assertSame([12], $component->instance()->getTable()->getPaginationPageOptions());
        }
        Livewire::test(Favorites::class)->assertSee('Belum ada produk favorit')->assertSee('Buka Produk')
            ->assertSee(ProductResource::getUrl(), false);
    }

    public function test_native_table_search_filters_and_pagination_keep_original_results(): void
    {
        $products = Product::factory()->count(13)->create(['is_active' => true]);
        $inactive = Product::factory()->create(['name' => 'Kompor uji nonaktif', 'is_active' => false]);
        $component = Livewire::test(ProductStock::class)->assertCountTableRecords(14);
        $this->assertCount(12, $component->instance()->getTableRecords());
        $component->call('gotoPage', 2);
        $this->assertCount(2, $component->instance()->getTableRecords());
        $component->searchTable('Kompor uji nonaktif')->assertCanSeeTableRecords([$inactive])->assertCountTableRecords(1);
        $this->assertSame(1, $component->get('rows')->currentPage());
        $component->searchTable('')->filterTable('status', 'active')->assertCountTableRecords(13)->assertCanNotSeeTableRecords([$inactive]);
        $component->filterTable('order', 'oldest');
        $this->assertEquals($products->first()->id, $component->instance()->getTableRecords()->first()->id);
        $component->filterTable('status', 'all')->assertCountTableRecords(14);
    }

    public function test_stock_dates_are_readable_and_have_no_favorite_action(): void
    {
        $product = Product::factory()->create();
        Livewire::test(ProductStock::class)->set('startDate', '2026-11-12')->set('endDate', '2026-11-12')->call('applyDates')
            ->assertSee('Periode diterapkan: 12 Nov 2026')->assertSee('1 hari.')
            ->assertTableActionDoesNotExist('favorite')->assertDontSee('Favoritkan')
            ->assertTableActionHasUrl('viewProduct', ProductResource::getUrl('index', ['search' => $product->name]), $product);
    }

    public function test_favorite_removal_updates_the_table_immediately(): void
    {
        $product = Product::factory()->create();
        Favorite::factory()->create(['user_id' => auth()->id(), 'product_id' => $product->id]);
        Livewire::test(Favorites::class)->callTableAction('removeFavorite', $product)->assertHasNoTableActionErrors()
            ->assertDontSee($product->name)->assertSee('Belum ada produk favorit');
        $this->assertDatabaseMissing('favorites', ['user_id' => auth()->id(), 'product_id' => $product->id]);
    }

    public function test_inbox_header_and_table_actions_preserve_mailbox_behavior(): void
    {
        $message = InternalMessage::factory()->create(['recipient_id' => auth()->id()]);
        $entry = MailboxEntry::factory()->create(['user_id' => auth()->id(), 'internal_message_id' => $message->id]);
        $component = Livewire::test(Inbox::class)->assertActionHasLabel('compose', 'Tulis pesan')
            ->callAction('compose')->assertSet('showForm', true)->call('closeForm');
        $component->callTableAction('read', $entry)->assertSee($message->body);
        $this->assertNotNull($entry->fresh()->read_at);
        $component->callTableAction('unread', $entry);
        $this->assertNull($entry->fresh()->read_at);
        $component->callTableAction('star', $entry);
        $this->assertTrue($entry->fresh()->is_starred);
        $component->callTableAction('archive', $entry)->assertDontSee($message->subject);
        $component->filterTable('status', 'archived')->assertCanSeeTableRecords([$entry]);
        $component->callTableAction('archive', $entry);
        $this->assertNull($entry->fresh()->archived_at);
    }

    public function test_invoice_action_opens_existing_snapshot_and_print_control(): void
    {
        $order = Order::factory()->create();
        Livewire::test(Invoices::class)->callTableAction('invoice', $order)->assertSet('selectedId', $order->id)
            ->assertSee('Invoice '.$order->order_number)->assertSee('bukan bukti pembayaran')->assertSee('Cetak / simpan PDF');
    }

    public function test_dashboard_has_explicit_waiting_copy_refresh_and_activity_states(): void
    {
        $this->travelTo(now()->setDate(2026, 11, 12)->startOfDay());
        $order = Order::factory()->create(['status' => 'confirmed', 'start_date' => today(), 'end_date' => today()->addDay()]);
        $component = Livewire::test(Dashboard::class)->assertSee('0 pesanan menunggu lebih dari 24 jam')
            ->assertSee('cn-refresh-icon')->assertSee('cn-user-role')->assertSee('cn-day-active')->assertSee('cn-day-empty')
            ->assertSee('class="cn-button cn-agenda-action"', false)->assertSee($order->order_number);
        $component->call('refreshReport')->assertSee('Jadwal terdekat');
    }

    public function test_account_view_does_not_change_values_or_simulation(): void
    {
        $settings = BusinessSetting::factory()->create(['id' => 1, 'bank_name' => 'Bank uji', 'bank_account' => '1234567890', 'bank_holder' => 'Pemilik uji', 'payment_demo' => true]);
        $before = $settings->getAttributes();
        Livewire::test(PaymentSettings::class)->assertSet('bankName', 'Bank uji')->assertSet('accountNumber', '1234567890')
            ->assertSet('accountHolder', 'Pemilik uji')->assertSet('demo', true)->assertSee('cw-simulation-alert')->assertSee('cw-save-account')
            ->assertSee('Memproses rekening')->call('save')->assertHasNoErrors()->assertSee('Rekening pembayaran disimpan');
        $this->assertSame($before['bank_account'], $settings->fresh()->bank_account);
        $this->assertTrue($settings->fresh()->payment_demo);
    }

    public function test_table_and_account_load_failures_show_recovery_without_sql_details(): void
    {
        $resolver = Model::getConnectionResolver();
        $broken = Mockery::mock(ConnectionResolverInterface::class);
        $broken->shouldReceive('connection')->andThrow(new QueryException('mysql', 'sensitive query', [], new \PDOException('connection lost')));
        Model::setConnectionResolver($broken);
        try {
            $table = Livewire::test(Favorites::class)->assertSee('Data belum dapat dimuat')->assertSee('Coba lagi')->assertDontSee('sensitive query');
            $settings = Livewire::test(PaymentSettings::class)->assertSee('Rekening belum dapat dimuat')->assertSee('Coba lagi')->assertDontSee('sensitive query');
        } finally {
            Model::setConnectionResolver($resolver);
        }
        $table->call('$refresh')->assertSee('Belum ada produk favorit')->assertDontSee('Data belum dapat dimuat');
        $settings->call('retryLoad')->assertSee('Belum ada rekening tersimpan')->assertDontSee('Rekening belum dapat dimuat');
    }
}

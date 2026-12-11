<?php

namespace Tests\Feature;

use App\Filament\Resources\Categories\Pages\ManageCategories;
use App\Filament\Resources\Orders\Pages\ManageOrders;
use App\Filament\Resources\Payments\Pages\ManagePayments;
use App\Filament\Resources\Products\Pages\ManageProducts;
use App\Filament\Resources\Users\Pages\ManageUsers;
use App\Filament\TablePresentation;
use App\Models\Category;
use App\Models\Favorite;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\Payment;
use App\Models\Product;
use App\Models\User;
use Filament\Actions\Action;
use Filament\Actions\Testing\TestAction;
use Filament\Facades\Filament;
use Illuminate\Foundation\Testing\LazilyRefreshDatabase;
use Livewire\Livewire;
use Tests\TestCase;

class ResourceTablesTest extends TestCase
{
    use LazilyRefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->actingAs(User::factory()->create(['role' => 'admin']));
        Filament::setCurrentPanel(Filament::getPanel('admin'));
    }

    public function test_shared_formatters_preserve_zero_and_use_indonesian_dates_and_currency(): void
    {
        $this->assertSame('12 Nov 2026', TablePresentation::date('2026-11-12 14:35:59'));
        $this->assertSame('Rp60.000', TablePresentation::rupiah('60000.00'));
        $this->assertSame('Rp0', TablePresentation::rupiah(0));
        $this->assertSame('–', TablePresentation::rupiah(null));
        $this->assertSame('–', TablePresentation::date(null));
    }

    public function test_product_badges_thumbnail_and_favorite_toggle(): void
    {
        $product = Product::factory()->create(['stock' => TablePresentation::LOW_STOCK_THRESHOLD, 'is_active' => false]);
        $component = Livewire::test(ManageProducts::class)->assertSee('Nonaktif')->assertSee('Stok rendah');
        $table = $component->instance()->getTable();
        $this->assertSame('48px', $table->getColumn('image')->getImageWidth());
        $this->assertSame('48px', $table->getColumn('image')->getImageHeight());
        $this->assertTrue($table->getColumn('is_active')->isBadge());
        $component->callTableAction('favorite', $product)->assertHasNoTableActionErrors();
        $this->assertTrue(Favorite::where('user_id', auth()->id())->where('product_id', $product->id)->exists());
        $component->callTableAction('favorite', $product)->assertHasNoTableActionErrors();
        $this->assertFalse(Favorite::where('user_id', auth()->id())->where('product_id', $product->id)->exists());
    }

    public function test_historical_product_delete_is_visible_disabled_and_still_cannot_be_invoked(): void
    {
        $product = Product::factory()->create();
        OrderItem::factory()->for($product)->create();
        $component = Livewire::test(ManageProducts::class)
            ->assertTableActionVisible('delete', $product)->assertTableActionDisabled('delete', $product);
        $action = $component->instance()->getTable()->getAction('delete')->record($product);
        $this->assertStringContainsString('belum pernah masuk pesanan', $action->getAuthorizationMessage());
        $component->callTableAction('delete', $product);
        $this->assertModelExists($product);
    }

    public function test_unused_product_delete_requires_confirmation_and_can_be_cancelled(): void
    {
        $product = Product::factory()->create();
        $component = Livewire::test(ManageProducts::class)->assertTableActionEnabled('delete', $product)
            ->mountTableAction('delete', $product)->assertActionMounted(TestAction::make('delete')->table($product));
        $action = $component->instance()->getTable()->getAction('delete')->record($product);
        $this->assertSame('Ya, hapus', $action->getModalSubmitActionLabel());
        $this->assertSame('Batal', $action->getModalCancelActionLabel());
        $this->assertSame('Data yang dihapus tidak dapat dipulihkan. Lanjutkan menghapus?', $action->getModalDescription());
        $component->call('unmountAction');
        $this->assertModelExists($product);
    }

    public function test_category_link_uses_existing_product_filter_and_delete_remains_protected(): void
    {
        $category = Category::factory()->create();
        $product = Product::factory()->for($category)->create();
        $other = Product::factory()->create();
        $component = Livewire::test(ManageCategories::class)
            ->assertTableActionVisible('delete', $category)->assertTableActionDisabled('delete', $category);
        $column = $component->instance()->getTable()->getColumn('products_count')->record($category);
        parse_str(parse_url($column->getUrl(), PHP_URL_QUERY), $parameters);
        $this->assertEquals($category->id, $parameters['filters']['category_id']['value']);
        Livewire::test(ManageProducts::class)->filterTable('category_id', $category->id)
            ->assertCanSeeTableRecords([$product])->assertCanNotSeeTableRecords([$other]);
    }

    public function test_order_payment_and_user_status_columns_and_secondary_actions(): void
    {
        $order = Order::factory()->create();
        $orders = Livewire::test(ManageOrders::class)->assertSee('Belum dibayar');
        $this->assertTrue($orders->instance()->getTable()->getColumn('payment_state')->isBadge());
        $orders->assertTableActionDoesNotExist('changeStatus');
        $orders->mountTableAction('view', $order)->assertActionMounted(TestAction::make('view')->table($order));
        $payment = Payment::factory()->for($order)->create();
        $payments = Livewire::test(ManagePayments::class)->assertTableActionHasUrl('proof', route('payment.proof', $payment), $payment);
        foreach ($payments->instance()->getTable()->getRecordActions() as $action) {
            $this->assertInstanceOf(Action::class, $action);
        }
        $payments->assertTableActionHasLabel('approve', 'Terima pembayaran', $payment)
            ->assertTableActionHasLabel('reject', 'Tolak pembayaran', $payment)
            ->assertTableActionDoesNotExist('changeStatus');
        $payments->mountTableAction('approve', $payment)->assertActionMounted(TestAction::make('approve')->table($payment));
        $this->assertStringContainsString('Cocokkan nominal', $payments->instance()->getTable()->getAction('approve')->getModalDescription());
        $payments->call('unmountAction')->mountTableAction('reject', $payment)->assertActionMounted(TestAction::make('reject')->table($payment));
        $this->assertTrue($payments->instance()->getTable()->getColumn('order.status')->isBadge());
        $customer = User::factory()->create(['phone' => null]);
        Livewire::test(ManageUsers::class)->assertSee('Pelanggan')->assertSee('Admin')->assertSee('–')
            ->mountTableAction('edit', $customer)->assertActionMounted(TestAction::make('edit')->table($customer));
    }

    public function test_handed_over_order_is_tracked_by_ongoing_filter_across_dates(): void
    {
        $order = Order::factory()->create(['status' => 'confirmed',
            'start_date' => today()->subDays(3), 'end_date' => today()->subDay()]);
        Payment::factory()->for($order)->create(['status' => 'approved', 'amount' => $order->total_price]);
        $completed = Order::factory()->create(['status' => 'completed']);
        $pending = Order::factory()->create(['status' => 'pending']);

        Livewire::test(ManageOrders::class)->callTableAction('handover', $order)
            ->assertHasNoTableActionErrors();
        $this->assertSame('ongoing', $order->fresh()->status);
        $component = Livewire::test(ManageOrders::class)->filterTable('status', 'ongoing')
            ->assertCanSeeTableRecords([$order])
            ->assertCanNotSeeTableRecords([$completed, $pending]);
        $this->assertSame('15s', $component->instance()->getTable()->getPollingInterval());
        $this->assertSame('Memuat data...', __('filament-tables::table.loading', [], 'id'));
        $this->assertSame('1 hasil', trans_choice('filament-tables::table.result_count', 1, ['count' => 1], 'id'));
    }

    public function test_all_resource_empty_states_and_create_labels_are_consistent(): void
    {
        foreach ([ManageProducts::class => 'Produk', ManageCategories::class => 'Kategori', ManageOrders::class => 'Pesanan', ManageUsers::class => 'Pengguna'] as $page => $label) {
            $component = Livewire::test($page)->searchTable('no-matching-record-xyz');
            $this->assertSame('Belum ada '.strtolower($label), $component->instance()->getTable()->getEmptyStateHeading());
            $component->assertActionHasLabel('create', 'Buat '.$label)->mountAction('create')->assertActionMounted('create');
        }
        Livewire::test(ManagePayments::class)->assertSee('Belum ada bukti transfer')
            ->assertSee('Bukti transfer dari pelanggan akan muncul di sini.')->assertActionDoesNotExist('create');
    }
}

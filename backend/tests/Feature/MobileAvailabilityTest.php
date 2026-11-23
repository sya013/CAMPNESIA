<?php

namespace Tests\Feature;

use App\Filament\Pages\ProductStock;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\Payment;
use App\Models\Product;
use App\Models\User;
use Illuminate\Foundation\Testing\LazilyRefreshDatabase;
use Livewire\Livewire;
use Tests\TestCase;

class MobileAvailabilityTest extends TestCase
{
    use LazilyRefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->travelTo(now()->setDate(2026, 11, 13)->startOfDay());
    }

    private function reserve(Product $product, string $start, string $end, int $quantity, string $status = 'confirmed', ?string $due = null): Order
    {
        $order = Order::factory()->create(['start_date' => $start, 'end_date' => $end, 'status' => $status, 'payment_due_at' => $due]);
        OrderItem::factory()->for($order)->for($product)->create(['quantity' => $quantity]);

        return $order;
    }

    public function test_daily_availability_matches_admin_peak_and_month_reports_only_full_dates(): void
    {
        $product = Product::factory()->create(['stock' => 5]);
        $this->reserve($product, '2026-11-18', '2026-11-19', 2);
        $this->reserve($product, '2026-11-19', '2026-11-20', 3, 'ongoing');
        $this->reserve($product, '2026-11-21', '2026-11-21', 5, 'pending');
        $response = $this->getJson('/api/v1/products/'.$product->id.'/availability?start_date=2026-11-18&end_date=2026-11-22')
            ->assertOk()->assertJsonPath('data.minimum_available', 0)->assertJsonPath('data.days', [
                ['date' => '2026-11-18', 'available' => 3], ['date' => '2026-11-19', 'available' => 0],
                ['date' => '2026-11-20', 'available' => 2], ['date' => '2026-11-21', 'available' => 0], ['date' => '2026-11-22', 'available' => 5],
            ]);
        $this->getJson('/api/v1/products/'.$product->id.'/unavailable-dates?month=2026-11')->assertOk()
            ->assertJsonPath('data.unavailable_dates', ['2026-11-19', '2026-11-21']);
        $this->actingAs(User::factory()->create(['role' => 'admin']));
        $admin = Livewire::test(ProductStock::class)->set('startDate', '2026-11-18')->set('endDate', '2026-11-22')->call('applyDates')->assertHasNoErrors();
        $this->assertSame($product->stock - $admin->instance()->reserved($product->id), $response->json('data.minimum_available'));
    }

    public function test_nonoverlapping_reservations_leave_capacity_instead_of_being_summed(): void
    {
        $product = Product::factory()->create(['stock' => 3]);
        $this->reserve($product, '2026-11-18', '2026-11-18', 2);
        $this->reserve($product, '2026-11-20', '2026-11-20', 2);
        $this->getJson('/api/v1/products/'.$product->id.'/availability?start_date=2026-11-18&end_date=2026-11-20')
            ->assertOk()->assertJsonPath('data.minimum_available', 1);
        $this->getJson('/api/v1/products/'.$product->id.'/unavailable-dates?month=2026-11')->assertJsonPath('data.unavailable_dates', []);
    }

    public function test_expired_pending_and_terminal_orders_follow_existing_reservation_rules(): void
    {
        $product = Product::factory()->create(['stock' => 10]);
        foreach (['completed', 'cancelled'] as $status) {
            $this->reserve($product, '2026-11-18', '2026-11-18', 10, $status);
        }
        $this->reserve($product, '2026-11-18', '2026-11-18', 10, 'pending', '2026-11-12 00:00:00');
        $this->reserve($product, '2026-11-18', '2026-11-18', 1, 'pending', '2026-11-14 00:00:00');
        foreach (['pending', 'approved', 'rejected'] as $status) {
            $order = $this->reserve($product, '2026-11-18', '2026-11-18', $status === 'rejected' ? 10 : 2, 'pending', '2026-11-12 00:00:00');
            Payment::factory()->for($order)->create(['status' => $status]);
        }
        $this->getJson('/api/v1/products/'.$product->id.'/availability?start_date=2026-11-18&end_date=2026-11-18')
            ->assertOk()->assertJsonPath('data.minimum_available', 5);
    }

    public function test_catalog_filter_applies_before_pagination_and_keeps_search_and_category_filters(): void
    {
        $full = Product::factory()->create(['stock' => 1, 'name' => 'A penuh']);
        $free = Product::factory()->for($full->category)->create(['stock' => 2, 'name' => 'B tersedia']);
        $this->reserve($full, '2026-11-19', '2026-11-19', 1);
        Product::factory()->create(['stock' => 0]);
        Product::factory()->create(['is_active' => false]);
        $this->getJson('/api/v1/products?start_date=2026-11-18&end_date=2026-11-20&per_page=1')
            ->assertOk()->assertJsonPath('meta.total', 1)->assertJsonPath('data.0.id', $free->id);
        $this->getJson('/api/v1/products?start_date=2026-11-18&end_date=2026-11-20&search=tersedia&category='.$full->category_id)
            ->assertOk()->assertJsonPath('meta.total', 1)->assertJsonPath('data.0.id', $free->id);
        $this->getJson('/api/v1/products?start_date=2026-11-21&end_date=2026-11-21')->assertJsonPath('meta.total', 2);
    }

    public function test_invalid_ranges_and_months_return_validation_errors_and_hidden_products_return_404(): void
    {
        $product = Product::factory()->create();
        $path = '/api/v1/products/'.$product->id;
        $this->getJson($path.'/availability')->assertUnprocessable()->assertJsonValidationErrors(['start_date', 'end_date']);
        $this->getJson($path.'/availability?start_date=2026-11-12&end_date=2026-11-18')->assertUnprocessable()->assertJsonValidationErrors('start_date');
        $this->getJson($path.'/availability?start_date=2026-11-18&end_date=2026-11-17')->assertUnprocessable()->assertJsonValidationErrors('end_date');
        $this->getJson($path.'/unavailable-dates?month=2026-13')->assertUnprocessable()->assertJsonValidationErrors('month');
        $this->getJson('/api/v1/products?start_date=2026-11-18')->assertUnprocessable()->assertJsonValidationErrors('end_date');
        $this->getJson('/api/v1/products?end_date=2026-11-18')->assertUnprocessable()->assertJsonValidationErrors('start_date');
        $product->update(['is_active' => false]);
        $this->getJson($path.'/availability?start_date=2026-11-18&end_date=2026-11-20')->assertNotFound();
        $this->getJson($path.'/unavailable-dates?month=2026-11')->assertNotFound();
        $product->update(['is_active' => true]);
        $product->category->update(['is_active' => false]);
        $this->getJson($path.'/unavailable-dates?month=2026-11')->assertNotFound();
    }
}

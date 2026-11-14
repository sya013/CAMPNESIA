<?php

namespace Tests\Feature;

use App\Models\Order;
use App\Models\OrderItem;
use App\Models\Product;
use App\Models\User;
use App\Services\OrderService;
use App\Services\OrderStatusService;
use Illuminate\Foundation\Testing\LazilyRefreshDatabase;
use Illuminate\Validation\ValidationException;
use Laravel\Sanctum\Sanctum;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class StockAvailabilityTest extends TestCase
{
    use LazilyRefreshDatabase;

    private function reserve(Product $product, string $start, string $end, int $qty, string $status = 'pending'): Order
    {
        $order = Order::factory()->create(['start_date' => $start, 'end_date' => $end, 'status' => $status]);
        OrderItem::factory()->for($order)->for($product)->create(['quantity' => $qty]);

        return $order;
    }

    public static function reservingStatuses(): array
    {
        return [['pending'], ['confirmed'], ['ongoing']];
    }

    #[DataProvider('reservingStatuses')]
    public function test_returns_422_for_overlapping_reservations_without_partial_order(string $status): void
    {
        $this->travelTo(now()->setDate(2026, 11, 10));
        $product = Product::factory()->create(['stock' => 2]);
        $this->reserve($product, '2026-11-12', '2026-11-15', 2, $status);
        Sanctum::actingAs(User::factory()->create());
        $this->postJson('/api/v1/orders', ['start_date' => '2026-11-15', 'end_date' => '2026-11-16',
            'items' => [['product_id' => $product->id, 'quantity' => 1]]])->assertUnprocessable()->assertJsonValidationErrors('items.0.quantity');
        $this->assertDatabaseCount('orders', 1);
        $this->assertDatabaseCount('order_items', 1);
    }

    public function test_nonconcurrent_reservations_use_peak_occupancy_instead_of_sum(): void
    {
        $this->travelTo(now()->setDate(2026, 11, 10));
        $product = Product::factory()->create(['stock' => 3]);
        $this->reserve($product, '2026-11-11', '2026-11-11', 2);
        $this->reserve($product, '2026-11-13', '2026-11-13', 2);
        Sanctum::actingAs(User::factory()->create());
        $this->postJson('/api/v1/orders', ['start_date' => '2026-11-11', 'end_date' => '2026-11-13',
            'items' => [['product_id' => $product->id, 'quantity' => 1]]])->assertCreated();
        $this->assertDatabaseCount('orders', 3);
    }

    public function test_cancelled_and_completed_orders_do_not_hold_stock(): void
    {
        $this->travelTo(now()->setDate(2026, 11, 10));
        $product = Product::factory()->create(['stock' => 1]);
        $this->reserve($product, '2026-11-11', '2026-11-12', 1, 'cancelled');
        $this->reserve($product, '2026-11-11', '2026-11-12', 1, 'completed');
        Sanctum::actingAs(User::factory()->create());
        $this->postJson('/api/v1/orders', ['start_date' => '2026-11-11', 'end_date' => '2026-11-12',
            'items' => [['product_id' => $product->id, 'quantity' => 1]]])->assertCreated();
    }

    public function test_multi_item_failure_rolls_back_the_whole_order(): void
    {
        $this->freezeTime();
        $first = Product::factory()->create();
        $second = Product::factory()->create(['stock' => 0]);
        Sanctum::actingAs(User::factory()->create());
        $this->postJson('/api/v1/orders', ['start_date' => today()->toDateString(), 'end_date' => today()->toDateString(),
            'items' => [['product_id' => $first->id, 'quantity' => 1], ['product_id' => $second->id, 'quantity' => 1]]])->assertUnprocessable();
        $this->assertDatabaseCount('orders', 0);
        $this->assertDatabaseCount('order_items', 0);
    }

    public function test_inactive_product_cannot_be_ordered(): void
    {
        $this->freezeTime();
        $product = Product::factory()->create(['is_active' => false]);
        Sanctum::actingAs(User::factory()->create());
        $this->postJson('/api/v1/orders', ['start_date' => today()->toDateString(), 'end_date' => today()->toDateString(),
            'items' => [['product_id' => $product->id, 'quantity' => 1]]])->assertUnprocessable()->assertJsonValidationErrors('items.0.product_id');
        $this->assertDatabaseCount('orders', 0);
    }

    public function test_admin_cancellation_releases_stock_and_terminal_order_cannot_be_reopened(): void
    {
        $this->freezeTime();
        $product = Product::factory()->create(['stock' => 1]);
        $order = $this->reserve($product, today()->toDateString(), today()->toDateString(), 1);
        $admin = User::factory()->create(['role' => 'admin']);
        app(OrderStatusService::class)->change($admin, $order, 'cancelled');
        $new = app(OrderService::class)->create(User::factory()->create(), ['start_date' => today()->toDateString(), 'end_date' => today()->toDateString(),
            'items' => [['product_id' => $product->id, 'quantity' => 1]]]);
        $this->assertSame('pending',$new->status);
        $this->expectException(ValidationException::class);
        app(OrderStatusService::class)->change($admin,$order,'confirmed');
    }
}

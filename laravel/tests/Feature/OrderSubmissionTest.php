<?php

namespace Tests\Feature;

use App\Filament\Resources\Orders\Pages\ManageOrders;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\Payment;
use App\Models\Product;
use App\Models\User;
use Illuminate\Foundation\Testing\LazilyRefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Livewire\Livewire;
use Tests\TestCase;

class OrderSubmissionTest extends TestCase
{
    use LazilyRefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->travelTo(now()->setDate(2026, 11, 13)->startOfDay());
    }

    public function test_partially_full_range_has_structured_failure_and_multi_product_creation_is_atomic(): void
    {
        Sanctum::actingAs(User::factory()->create());
        $first = Product::factory()->create(['stock' => 5]);
        $full = Product::factory()->create(['name' => 'Carrier pengujian', 'stock' => 4]);
        $existing = Order::factory()->create(['start_date' => '2026-11-19', 'end_date' => '2026-11-19', 'status' => 'confirmed']);
        OrderItem::factory()->for($existing)->for($full)->create(['quantity' => 3]);
        $message = 'Carrier pengujian tersisa 1 unit pada 18–20 Nov 2026.';

        $this->postJson('/api/v1/orders', [
            'start_date' => '2026-11-18', 'end_date' => '2026-11-20',
            'items' => [['product_id' => $first->id, 'quantity' => 1], ['product_id' => $full->id, 'quantity' => 2]],
        ])->assertUnprocessable()->assertJsonPath('message', $message)->assertJsonPath('code', 'stock_unavailable')
            ->assertJsonValidationErrors('items.1.quantity')->assertJsonPath('data', [
                'product_id' => $full->id, 'product_name' => $full->name, 'requested_quantity' => 2,
                'available_quantity' => 1, 'start_date' => '2026-11-18', 'end_date' => '2026-11-20', 'first_unavailable_date' => '2026-11-19',
            ]);
        $this->assertDatabaseCount('orders', 1);
        $this->assertDatabaseCount('order_items', 1);
    }

    public function test_header_idempotency_and_payment_option_are_saved_and_conflicting_payloads_are_rejected(): void
    {
        Sanctum::actingAs(User::factory()->create());
        $product = Product::factory()->create(['stock' => 1, 'price_per_day' => 75000]);
        $payload = ['start_date' => '2026-11-18', 'end_date' => '2026-11-20', 'payment_option' => 'deposit_50',
            'items' => [['product_id' => $product->id, 'quantity' => 1]]];
        $headers = ['Idempotency-Key' => str_repeat('x', 32)];
        $response = $this->postJson('/api/v1/orders', $payload, $headers)->assertCreated()
            ->assertJsonPath('data.payment_option', 'deposit_50')->assertJsonPath('data.total_price', 225000);
        $this->postJson('/api/v1/orders', $payload, $headers)->assertCreated()->assertJsonPath('data.id', $response->json('data.id'));
        $payload['payment_option'] = 'full';
        $this->postJson('/api/v1/orders', $payload, $headers)->assertConflict();
        $payload['request_key'] = str_repeat('y', 32);
        $this->postJson('/api/v1/orders', $payload, $headers)->assertUnprocessable()->assertJsonValidationErrors('request_key');
        $this->assertDatabaseCount('orders', 1);
        $this->assertDatabaseHas('orders', ['request_key' => $headers['Idempotency-Key'], 'payment_option' => 'deposit_50']);
    }

    public function test_legacy_payload_remains_valid_full_payment_is_saved_and_invalid_dates_are_rejected(): void
    {
        Sanctum::actingAs(User::factory()->create());
        $product = Product::factory()->create(['stock' => 5]);
        $payload = ['start_date' => '2026-11-18', 'end_date' => '2026-11-20', 'items' => [['product_id' => $product->id, 'quantity' => 1]]];
        $this->postJson('/api/v1/orders', $payload)->assertCreated()->assertJsonPath('data.payment_option', null);
        $this->postJson('/api/v1/orders', [...$payload, 'payment_option' => 'full'])->assertCreated()->assertJsonPath('data.payment_option', 'full');
        $this->postJson('/api/v1/orders', [...$payload, 'payment_option' => 'other'])->assertUnprocessable()->assertJsonValidationErrors('payment_option');
        $this->postJson('/api/v1/orders', [...$payload, 'start_date' => '2026-11-12'])->assertUnprocessable()->assertJsonValidationErrors('start_date');
        $this->postJson('/api/v1/orders', [...$payload, 'end_date' => '2026-11-17'])->assertUnprocessable()->assertJsonValidationErrors('end_date');
        $this->assertDatabaseCount('orders', 2);
    }

    public function test_admin_creation_shows_stock_validation_and_saves_payment_option(): void
    {
        $this->actingAs(User::factory()->create(['role' => 'admin']));
        $customer = User::factory()->create();
        $product = Product::factory()->create(['stock' => 0]);
        $payload = ['user_id' => $customer->id, 'start_date' => '2026-11-18', 'end_date' => '2026-11-20', 'payment_option' => 'full',
            'items' => [['product_id' => $product->id, 'quantity' => 1]]];
        Livewire::test(ManageOrders::class)->callAction('create', data: $payload)->assertHasActionErrors();
        $this->assertDatabaseCount('orders', 0);
        $product->update(['stock' => 1]);
        Livewire::test(ManageOrders::class)->callAction('create', data: $payload)->assertHasNoActionErrors();
        $this->assertDatabaseHas('orders', ['user_id' => $customer->id, 'payment_option' => 'full']);
    }

    public function test_existing_payment_rejection_reason_is_visible_only_on_owned_orders(): void
    {
        $owner = User::factory()->create();
        $order = Order::factory()->for($owner)->create();
        Payment::factory()->for($order)->create(['status' => 'rejected', 'review_note' => 'Bukti pengujian tidak terbaca.']);
        Sanctum::actingAs($owner);
        $this->getJson('/api/v1/orders/'.$order->id)->assertOk()->assertJsonPath('data.payments.0.review_note', 'Bukti pengujian tidak terbaca.');
        Sanctum::actingAs(User::factory()->create());
        $this->getJson('/api/v1/orders/'.$order->id)->assertNotFound();
    }
}

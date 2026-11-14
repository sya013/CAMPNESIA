<?php

namespace Tests\Feature;

use App\Models\Order;
use App\Models\Product;
use App\Models\User;
use Illuminate\Foundation\Testing\LazilyRefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class FlutterOrderIntegrationTest extends TestCase
{
    use LazilyRefreshDatabase;

    private function payload(Product $product): array
    {
        return ['request_key' => str_repeat('a', 32), 'start_date' => today()->addDay()->toDateString(), 'end_date' => today()->addDays(3)->toDateString(), 'items' => [['product_id' => $product->id, 'quantity' => 2]]];
    }

    public function test_flutter_order_contains_owner_number_snapshots_and_server_total(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);
        $product = Product::factory()->create(['price_per_day' => 75000, 'stock' => 8]);
        $data = $this->payload($product);
        $data['total_price'] = 1;
        $data['items'][0]['price'] = 1;
        $this->postJson('/api/v1/orders', $data)->assertCreated()->assertJsonPath('data.user_id', $user->id)
            ->assertJsonPath('data.total_price', 450000)->assertJsonPath('data.status', 'pending')
            ->assertJsonPath('data.items.0.price', 75000)->assertJsonPath('data.items.0.rental_days', 3);
        $this->getJson('/api/v1/orders')->assertOk()->assertJsonPath('meta.total', 1)->assertJsonPath('data.0.user_id', $user->id);
    }

    public function test_retry_reuses_saved_order_even_after_stock_and_price_change(): void
    {
        Sanctum::actingAs(User::factory()->create());
        $product = Product::factory()->create(['price_per_day' => 75000, 'stock' => 2]);
        $data = $this->payload($product);
        $first = $this->postJson('/api/v1/orders', $data)->assertCreated();
        $product->update(['price_per_day' => 90000]);
        $this->postJson('/api/v1/orders', $data)->assertCreated()->assertJsonPath('data.id', $first->json('data.id'))->assertJsonPath('data.total_price', 450000);
        $this->assertDatabaseCount('orders', 1);
        $this->assertDatabaseCount('order_items', 1);
        $this->assertSame($data['request_key'], Order::query()->firstOrFail()->request_key);
    }

    public function test_same_key_with_changed_contents_conflicts_and_other_user_is_separate(): void
    {
        Sanctum::actingAs(User::factory()->create());
        $product = Product::factory()->create(['stock' => 20]);
        $data = $this->payload($product);
        $this->postJson('/api/v1/orders', $data)->assertCreated();
        $changed = $data;
        $changed['items'][0]['quantity'] = 1;
        $this->postJson('/api/v1/orders', $changed)->assertConflict();
        Sanctum::actingAs(User::factory()->create());
        $this->getJson('/api/v1/orders')->assertJsonPath('meta.total', 0);
        $this->postJson('/api/v1/orders', $data)->assertCreated();
        $this->assertDatabaseCount('orders', 2);
    }

    public function test_invalid_request_key_is_rejected(): void
    {
        Sanctum::actingAs(User::factory()->create());
        $data = $this->payload(Product::factory()->create());
        $data['request_key'] = '../../invalid';
        $this->postJson('/api/v1/orders', $data)->assertUnprocessable()->assertJsonValidationErrors('request_key');
        $this->assertDatabaseCount('orders', 0);
    }
}

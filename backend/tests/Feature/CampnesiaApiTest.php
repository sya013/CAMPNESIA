<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Order;
use App\Models\Product;
use App\Models\User;
use Illuminate\Foundation\Testing\LazilyRefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class CampnesiaApiTest extends TestCase
{
    use LazilyRefreshDatabase;

    public function test_register_creates_customer_and_token_and_ignores_role_injection(): void
    {
        $response = $this->postJson('/api/v1/register', [
            'name' => 'Pelanggan', 'email' => 'customer@example.test', 'password' => 'Password123!',
            'password_confirmation' => 'Password123!', 'role' => 'admin',
        ]);
        $response->assertCreated()->assertJsonPath('data.user.role', 'customer')->assertJsonStructure(['data' => ['token', 'token_type', 'user']]);
        $this->assertDatabaseHas('users', ['email' => 'customer@example.test', 'role' => 'customer']);
        $this->assertTrue(Hash::check('Password123!', User::query()->where('email', 'customer@example.test')->firstOrFail()->password));
        $this->assertDatabaseCount('personal_access_tokens', 1);
        $this->assertStringNotContainsString('password', $response->getContent());
    }

    public function test_register_returns_422_for_missing_fields_without_creating_user(): void
    {
        $this->postJson('/api/v1/register', [])->assertUnprocessable()->assertJsonValidationErrors(['name', 'email', 'password']);
        $this->assertDatabaseCount('users', 0);
    }

    public function test_login_returns_token_for_correct_password(): void
    {
        User::factory()->create(['email' => 'login@example.test', 'password' => 'Password123!']);
        $this->postJson('/api/v1/login', ['email' => 'login@example.test', 'password' => 'Password123!'])->assertOk()->assertJsonPath('data.token_type', 'Bearer');
        $this->assertDatabaseCount('personal_access_tokens', 1);
    }

    public function test_login_returns_422_for_wrong_password_and_creates_no_token(): void
    {
        $user = User::factory()->create();
        $this->postJson('/api/v1/login', ['email' => $user->email, 'password' => 'wrong'])->assertUnprocessable()->assertJsonValidationErrors('email');
        $this->assertDatabaseCount('personal_access_tokens', 0);
    }

    public function test_user_returns_401_without_token(): void
    {
        $this->getJson('/api/v1/user')->assertUnauthorized();
    }

    public function test_logout_revokes_only_the_current_bearer_token(): void
    {
        $user = User::factory()->create();
        $first = $user->createToken('first');
        $second = $user->createToken('second');
        $this->withToken($first->plainTextToken)->postJson('/api/v1/logout')->assertOk();
        $this->assertDatabaseMissing('personal_access_tokens', ['id' => $first->accessToken->id]);
        $this->assertDatabaseHas('personal_access_tokens', ['id' => $second->accessToken->id]);
        auth()->forgetGuards();
        $this->withToken($first->plainTextToken)->getJson('/api/v1/user')->assertUnauthorized();
    }

    public function test_profile_updates_allowed_fields_and_ignores_role_and_password(): void
    {
        $user = User::factory()->create(['password' => 'Original123!']);
        Sanctum::actingAs($user);
        $this->putJson('/api/v1/profile', ['name' => 'Nama Baru', 'phone' => null, 'address' => 'Bandung', 'role' => 'admin', 'password' => 'Changed123!'])
            ->assertOk()->assertJsonPath('data.name', 'Nama Baru');
        $this->assertDatabaseHas('users', ['id' => $user->id, 'role' => 'customer', 'phone' => null, 'address' => 'Bandung']);
        $this->assertTrue(Hash::check('Original123!', $user->fresh()->password));
    }

    public function test_profile_rejects_another_users_email_with_422(): void
    {
        $user = User::factory()->create();
        $other = User::factory()->create();
        Sanctum::actingAs($user);
        $this->putJson('/api/v1/profile', ['email' => $other->email])->assertUnprocessable()->assertJsonValidationErrors('email');
        $this->assertSame($user->email, $user->fresh()->email);
    }

    public function test_product_list_filters_category_status_search_and_pagination(): void
    {
        $category = Category::factory()->create();
        $product = Product::factory()->for($category)->create(['name' => 'Tenda target']);
        Product::factory()->for($category)->create(['is_active' => false]);
        Product::factory()->create();
        $this->getJson('/api/v1/products?category='.$category->id.'&status=active&search=target&per_page=1')
            ->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.id', $product->id)->assertJsonPath('meta.per_page', 1);
        $this->getJson('/api/v1/products?category='.$category->id.'&status=inactive')->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.is_active', false);
    }

    public function test_inactive_categories_and_products_are_hidden_from_public_catalog(): void
    {
        $category = Category::factory()->create(['is_active' => false]);
        $product = Product::factory()->for($category)->create();
        $this->getJson('/api/v1/categories')->assertOk()->assertJsonCount(0, 'data');
        $this->getJson('/api/v1/products')->assertOk()->assertJsonCount(0, 'data');
        $this->getJson('/api/v1/products/'.$product->id)->assertNotFound();
    }

    public function test_product_detail_returns_public_image_url_and_integer_price(): void
    {
        $product = Product::factory()->create(['price_per_day' => 75000, 'image' => 'products/tenda.jpg']);
        $this->getJson('/api/v1/products/'.$product->id)->assertOk()->assertJsonPath('data.price_per_day', 75000)
            ->assertJsonPath('data.image_url', url('/storage/products/tenda.jpg'));
    }

    public function test_order_uses_server_price_and_inclusive_days_and_ignores_client_total(): void
    {
        $this->travelTo(now()->setDate(2026, 11, 10));
        $user = User::factory()->create();
        Sanctum::actingAs($user);
        $product = Product::factory()->create(['price_per_day' => 50000, 'stock' => 4]);
        $response = $this->postJson('/api/v1/orders', [
            'start_date' => '2026-11-11', 'end_date' => '2026-11-13', 'total_price' => 1, 'status' => 'completed',
            'items' => [['product_id' => $product->id, 'quantity' => 2, 'price' => 1, 'subtotal' => 1]],
        ]);
        $response->assertCreated()->assertJsonPath('data.total_price', 300000)->assertJsonPath('data.status', 'pending')
            ->assertJsonPath('data.items.0.price', 50000)->assertJsonPath('data.items.0.rental_days', 3);
        $this->assertMatchesRegularExpression('/^CMP-20261110-[A-Z0-9]{5}$/', $response->json('data.order_number'));
        $this->assertDatabaseHas('orders', ['user_id' => $user->id, 'total_price' => 300000]);
        $this->assertDatabaseHas('order_items', ['product_id' => $product->id, 'quantity' => 2, 'subtotal' => 300000]);
    }

    public function test_same_day_rental_is_one_day(): void
    {
        $this->freezeTime();
        Sanctum::actingAs(User::factory()->create());
        $product = Product::factory()->create(['price_per_day' => 25000]);
        $this->postJson('/api/v1/orders', ['start_date' => today()->toDateString(), 'end_date' => today()->toDateString(),
            'items' => [['product_id' => $product->id, 'quantity' => 1]]])->assertCreated()->assertJsonPath('data.total_price', 25000);
    }

    public function test_order_rejects_duplicate_products_and_invalid_dates_with_422(): void
    {
        Sanctum::actingAs(User::factory()->create());
        $product = Product::factory()->create();
        $this->postJson('/api/v1/orders', ['start_date' => '2020-01-02', 'end_date' => '2020-01-01',
            'items' => [['product_id' => $product->id, 'quantity' => 1], ['product_id' => $product->id, 'quantity' => 1]]])
            ->assertUnprocessable()->assertJsonValidationErrors(['start_date', 'end_date', 'items.0.product_id']);
        $this->assertDatabaseCount('orders', 0);
    }

    public function test_orders_are_only_visible_to_their_owner_even_for_admin_api_token(): void
    {
        $owner = User::factory()->create();
        $other = User::factory()->create(['role' => 'admin']);
        $order = Order::factory()->for($owner)->create();
        Sanctum::actingAs($other);
        $this->getJson('/api/v1/orders')->assertOk()->assertJsonCount(0, 'data');
        $this->getJson('/api/v1/orders/'.$order->id)->assertNotFound();
        Sanctum::actingAs($owner);
        $this->getJson('/api/v1/orders/'.$order->id)->assertOk()->assertJsonPath('data.id', $order->id);
    }

    public function test_order_endpoints_require_authentication(): void
    {
        $this->getJson('/api/v1/orders')->assertUnauthorized();
        $this->postJson('/api/v1/orders',[])->assertUnauthorized();
    }
}

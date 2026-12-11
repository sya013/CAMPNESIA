<?php

namespace Tests\Feature;

use App\Filament\Resources\Orders\Pages\ManageOrders;
use App\Filament\Resources\Payments\Pages\ManagePayments;
use App\Filament\Resources\Products\Pages\ManageProducts;
use App\Filament\Resources\Users\Pages\ManageUsers;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\Payment;
use App\Models\Product;
use App\Models\User;
use App\Services\OrderStatusService;
use Filament\Facades\Filament;
use Illuminate\Auth\Access\AuthorizationException;
use Illuminate\Foundation\Testing\LazilyRefreshDatabase;
use Illuminate\Support\Facades\Gate;
use Illuminate\Support\Facades\Hash;
use Livewire\Livewire;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class CampnesiaAdminTest extends TestCase
{
    use LazilyRefreshDatabase;

    public static function roleMatrix(): array
    {
        return [['admin', true, true], ['customer', false, false]];
    }

    #[DataProvider('roleMatrix')]
    public function test_panel_and_policy_permissions_follow_role(string $role, bool $panel, bool $adminOnly): void
    {
        $user = User::factory()->create(['role' => $role]);
        $order = Order::factory()->create();
        $this->assertSame($panel, $user->canAccessPanel(Filament::getPanel('admin')));
        $this->assertSame($adminOnly, Gate::forUser($user)->allows('changeStatus', $order));
        $this->assertSame($adminOnly, Gate::forUser($user)->allows('viewAny', User::class));
        $this->assertSame($panel, Gate::forUser($user)->allows('create', Product::class));
        $this->assertSame($panel, Gate::forUser($user)->allows('viewAny', Order::class));
        $this->assertFalse(Gate::forUser($user)->allows('delete', $order));
    }

    public function test_customer_gets_403_when_accessing_admin_dashboard(): void
    {
        $this->actingAs(User::factory()->create())->get('/admin')->assertForbidden();
    }

    public function test_admin_resource_pages_render_successfully(): void
    {
        $this->actingAs(User::factory()->create(['role' => 'admin']));
        foreach (['/admin', '/admin/categories', '/admin/products', '/admin/orders', '/admin/users'] as $path) {
            $this->get($path)->assertOk();
        }
    }

    public function test_customer_cannot_access_user_management_or_change_status_service(): void
    {
        $customer = User::factory()->create(['role' => 'customer']);
        $order = Order::factory()->create();
        $this->actingAs($customer)->get('/admin/users')->assertForbidden();
        $this->expectException(AuthorizationException::class);
        app(OrderStatusService::class)->change($customer, $order, 'confirmed');
    }

    public function test_filament_order_creation_repeater_uses_server_calculation(): void
    {
        $this->freezeTime();
        $this->actingAs(User::factory()->create(['role' => 'admin']));
        Filament::setCurrentPanel(Filament::getPanel('admin'));
        $customer = User::factory()->create();
        $product = Product::factory()->create(['price_per_day' => 30000]);
        Livewire::test(ManageOrders::class)->callAction('create', data: [
            'user_id' => $customer->id, 'start_date' => today()->toDateString(), 'end_date' => today()->addDay()->toDateString(),
            'items' => [['product_id' => $product->id, 'quantity' => 2]],
        ])->assertHasNoActionErrors();
        $this->assertDatabaseHas('orders', ['user_id' => $customer->id, 'total_price' => 120000, 'status' => 'pending']);
    }

    public function test_user_form_persists_explicit_role_and_hashes_password(): void
    {
        $this->actingAs(User::factory()->create(['role' => 'admin']));
        Filament::setCurrentPanel(Filament::getPanel('admin'));
        Livewire::test(ManageUsers::class)->callAction('create', data: [
            'name' => 'Admin Kedua', 'email' => 'operator@example.test', 'password' => 'Secret12345!', 'role' => 'admin',
        ])->assertHasNoActionErrors();
        $user = User::query()->where('email', 'operator@example.test')->firstOrFail();
        $this->assertSame('admin', $user->role);
        $this->assertTrue(Hash::check('Secret12345!', $user->password));
    }

    public function test_user_form_rejects_the_retired_staff_role(): void
    {
        $this->actingAs(User::factory()->create(['role' => 'admin']));
        Filament::setCurrentPanel(Filament::getPanel('admin'));

        Livewire::test(ManageUsers::class)->callAction('create', data: [
            'name' => 'Role Tidak Valid', 'email' => 'retired-role@example.test',
            'password' => 'Secret12345!', 'role' => 'staff',
        ])->assertHasActionErrors(['role']);

        $this->assertDatabaseMissing('users', ['email' => 'retired-role@example.test']);
    }

    public function test_categories_with_products_and_products_with_order_history_cannot_be_deleted(): void
    {
        $admin = User::factory()->create(['role' => 'admin']);
        $product = Product::factory()->create();
        $this->assertFalse(Gate::forUser($admin)->allows('delete', $product->category));
        OrderItem::factory()->for($product)->create();
        $this->assertFalse(Gate::forUser($admin)->allows('delete', $product));
    }

    public function test_admin_status_table_action_persists_the_transition(): void
    {
        $this->actingAs(User::factory()->create(['role' => 'admin']));
        Filament::setCurrentPanel(Filament::getPanel('admin'));
        $order = Order::factory()->create();

        $payment = Payment::factory()->for($order)->create(['status' => 'rejected']);
        Livewire::test(ManagePayments::class)
            ->callTableAction('cancelOrder', $payment)
            ->assertHasNoTableActionErrors();

        $this->assertSame('cancelled', $order->fresh()->status);
    }

    public function test_customer_cannot_invoke_the_admin_status_action(): void
    {
        $this->actingAs(User::factory()->create(['role' => 'customer']));
        Filament::setCurrentPanel(Filament::getPanel('admin'));
        $order = Order::factory()->create();

        Livewire::test(ManageOrders::class)->assertForbidden();

        $this->assertSame('pending', $order->fresh()->status);
    }

    public function test_admin_cannot_demote_their_own_account(): void
    {
        $admin = User::factory()->create(['role' => 'admin']);
        $this->actingAs($admin);
        Filament::setCurrentPanel(Filament::getPanel('admin'));

        Livewire::test(ManageUsers::class)
            ->callTableAction('edit', $admin, data: ['name' => $admin->name, 'email' => $admin->email, 'role' => 'customer'])
            ->assertHasTableActionErrors(['role']);

        $this->assertSame('admin', $admin->fresh()->role);
    }

    public function test_product_stock_cannot_be_reduced_below_existing_reservations(): void
    {
        $this->freezeTime();
        $this->actingAs(User::factory()->create(['role' => 'admin']));
        Filament::setCurrentPanel(Filament::getPanel('admin'));
        $product = Product::factory()->create(['stock' => 3]);
        $order = Order::factory()->create(['start_date' => today(), 'end_date' => today()]);
        OrderItem::factory()->for($order)->for($product)->create(['quantity' => 2]);

        Livewire::test(ManageProducts::class)
            ->callTableAction('edit', $product, data: [
                'category_id' => $product->category_id, 'name' => $product->name,
                'slug' => $product->slug, 'price_per_day' => $product->price_per_day,
                'stock' => 1, 'is_active' => true,
            ])->assertHasTableActionErrors(['stock']);

        $this->assertSame(3, $product->fresh()->stock);
    }

    public function test_admin_order_modal_shows_stock_errors_and_creates_no_order(): void
    {
        $this->freezeTime();
        $this->actingAs(User::factory()->create(['role' => 'admin']));
        Filament::setCurrentPanel(Filament::getPanel('admin'));
        $customer = User::factory()->create();
        $product = Product::factory()->create(['stock' => 0]);

        Livewire::test(ManageOrders::class)->callAction('create', data: [
            'user_id' => $customer->id, 'start_date' => today()->toDateString(), 'end_date' => today()->toDateString(),
            'items' => [['product_id' => $product->id, 'quantity' => 1]],
        ])->assertHasActionErrors();

        $this->assertDatabaseCount('orders', 0);
    }

    public function test_admin_command_creates_an_admin_with_hashed_password(): void
    {
        $this->artisan('campnesia:admin', ['email' => 'admin-command@example.test'])
            ->expectsQuestion('Kata sandi admin (minimal 12 karakter)', 'AdminSecret123!')
            ->assertSuccessful();

        $user = User::query()->where('email', 'admin-command@example.test')->firstOrFail();
        $this->assertSame('admin', $user->role);
        $this->assertTrue(Hash::check('AdminSecret123!', $user->password));
    }
}

<?php

namespace Tests\Feature;

use App\Models\Order;
use App\Models\OrderItem;
use App\Models\Payment;
use App\Models\Product;
use App\Models\User;
use Illuminate\Foundation\Testing\LazilyRefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\Hash;
use Laravel\Sanctum\Sanctum;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class AccountLifecycleTest extends TestCase
{
    use LazilyRefreshDatabase;

    public function test_deletion_requires_authentication_and_the_current_password(): void
    {
        $this->deleteJson('/api/v1/account')->assertUnauthorized();
        $user = User::factory()->create();
        Sanctum::actingAs($user);
        $this->deleteJson('/api/v1/account')->assertUnprocessable()->assertJsonValidationErrors('password');
        $this->deleteJson('/api/v1/account', ['password' => 'wrong'])->assertUnprocessable()->assertJsonPath('code', 'invalid_password');
        $this->assertNull($user->fresh()->anonymized_at);
    }

    public static function activeStatuses(): array
    {
        return [['pending'], ['confirmed'], ['ongoing']];
    }

    #[DataProvider('activeStatuses')]
    public function test_active_orders_block_deletion_even_if_the_payment_deadline_passed(string $status): void
    {
        $user = User::factory()->create();
        Order::factory()->for($user)->create(['status' => $status, 'payment_due_at' => now()->subDay()]);
        $token = $user->createToken('mobile');
        $this->withToken($token->plainTextToken)->deleteJson('/api/v1/account', ['password' => 'password'])
            ->assertConflict()->assertJsonPath('code', 'account_has_active_orders');
        $this->assertNull($user->fresh()->anonymized_at);
        $this->assertDatabaseCount('personal_access_tokens', 1);
    }

    public function test_admin_and_staff_cannot_delete_themselves(): void
    {
        foreach (['admin', 'staff'] as $role) {
            $user = User::factory()->create(['role' => $role]);
            Sanctum::actingAs($user);
            $this->deleteJson('/api/v1/account', ['password' => 'password'])->assertForbidden()->assertJsonPath('code', 'account_deletion_forbidden');
            $this->assertNull($user->fresh()->anonymized_at);
        }
    }

    public function test_anonymization_keeps_history_revokes_all_sessions_and_frees_the_email(): void
    {
        $user = User::factory()->create(['phone' => '081234567890', 'address' => 'Alamat privat pengujian']);
        $email = $user->email;
        $order = Order::factory()->for($user)->create(['status' => 'completed']);
        $cancelled = Order::factory()->for($user)->create(['status' => 'cancelled']);
        $item = OrderItem::factory()->for($order)->create();
        $payment = Payment::factory()->for($order)->create(['status' => 'approved']);
        $first = $user->createToken('first');
        $user->createToken('second');
        DB::table('password_reset_tokens')->insert(['email' => $email, 'token' => Hash::make('old-token'), 'created_at' => now()]);
        DB::table('sessions')->insert(['id' => 'old-session', 'user_id' => $user->id, 'payload' => 'opaque', 'last_activity' => now()->timestamp]);
        $this->withToken($first->plainTextToken)->deleteJson('/api/v1/account', ['password' => 'password'])->assertOk();
        $anonymous = $user->fresh();
        $this->assertSame('Akun dihapus', $anonymous->name);
        $this->assertStringEndsWith('@deleted.invalid', $anonymous->email);
        $this->assertNull($anonymous->phone);
        $this->assertNull($anonymous->address);
        $this->assertNotNull($anonymous->anonymized_at);
        $this->assertFalse(Hash::check('password', $anonymous->password));
        $this->assertDatabaseCount('personal_access_tokens', 0);
        $this->assertDatabaseMissing('sessions', ['user_id' => $user->id]);
        $this->assertDatabaseMissing('password_reset_tokens', ['email' => $email]);
        $this->assertSame($user->id, $order->fresh()->user_id);
        $this->assertNotNull($cancelled->fresh());
        $this->assertNotNull($item->fresh());
        $this->assertNotNull($payment->fresh());
        auth()->forgetGuards();
        $this->withToken($first->plainTextToken)->getJson('/api/v1/user')->assertUnauthorized();
        $this->postJson('/api/v1/login', ['email' => $email, 'password' => 'password'])->assertUnprocessable();
        $this->postJson('/api/v1/register', ['name' => 'Pelanggan baru', 'email' => $email,
            'password' => 'PasswordBaru123!', 'password_confirmation' => 'PasswordBaru123!'])->assertCreated();
        $this->assertNotEquals($user->id, User::query()->where('email', $email)->firstOrFail()->id);
    }

    public function test_transaction_rolls_back_if_anonymization_fails(): void
    {
        $user = User::factory()->create();
        $token = $user->createToken('mobile');
        $fail = true;
        Event::listen('eloquent.updated: '.User::class, function (User $updated) use (&$fail): void {
            if ($fail && $updated->anonymized_at !== null) {
                throw new \RuntimeException('Kegagalan penyimpanan pengujian.');
            }
        });
        try {
            $this->withToken($token->plainTextToken)->deleteJson('/api/v1/account', ['password' => 'password'])->assertServerError();
        } finally {
            $fail = false;
        }
        $this->assertSame($user->email, $user->fresh()->email);
        $this->assertNull($user->fresh()->anonymized_at);
        $this->assertDatabaseCount('personal_access_tokens', 1);
    }

    public function test_requests_with_a_stale_user_cannot_restore_a_deleted_profile_or_create_orders(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);
        $this->deleteJson('/api/v1/account', ['password' => 'password'])->assertOk();
        Sanctum::actingAs($user);
        $this->putJson('/api/v1/profile', ['name' => 'Nama kembali'])->assertUnauthorized();
        $product = Product::factory()->create();
        $this->postJson('/api/v1/orders', ['start_date' => today()->toDateString(), 'end_date' => today()->toDateString(),
            'items' => [['product_id' => $product->id, 'quantity' => 1]]])->assertUnauthorized();
        $this->assertDatabaseCount('orders', 0);
    }
}

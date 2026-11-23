<?php

namespace Tests\Feature;

use App\Models\Order;
use App\Models\OrderItem;
use App\Models\Payment;
use App\Models\Product;
use App\Models\User;
use App\Services\StockAvailability;
use Illuminate\Console\Scheduling\Schedule;
use Illuminate\Foundation\Testing\LazilyRefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class CancelUnpaidOrdersTest extends TestCase
{
    use LazilyRefreshDatabase;

    public function test_command_runs_twice_without_touching_review_paid_or_terminal_orders(): void
    {
        $this->freezeTime();
        $this->assertSame(0, filter_var(config('orders.unpaid_cancellation_grace_hours'), FILTER_VALIDATE_INT));
        $eligible = Order::factory()->create(['payment_due_at' => now()]);
        $confirmed = Order::factory()->create(['status' => 'confirmed', 'payment_due_at' => now()->subSecond()]);
        $rejected = Order::factory()->create(['payment_due_at' => now()->subMinutes(2)]);
        Payment::factory()->for($rejected)->create(['status' => 'rejected']);
        $excluded = collect([
            Order::factory()->create(['payment_due_at' => now()->addSecond()]),
            Order::factory()->create(['payment_due_at' => now()->addHour()]),
            Order::factory()->create(['payment_due_at' => null]),
            Order::factory()->create(['status' => 'ongoing', 'payment_due_at' => now()->subDay()]),
            Order::factory()->create(['status' => 'completed', 'payment_due_at' => now()->subDay()]),
            Order::factory()->create(['status' => 'cancelled', 'payment_due_at' => now()->subDay(), 'cancellation_reason' => 'Alasan sebelumnya']),
        ]);
        foreach ([['pending', 50000], ['approved', 50000], ['approved', 100000]] as [$paymentStatus, $amount]) {
            $order = Order::factory()->create(['payment_due_at' => now()->subDay()]);
            Payment::factory()->for($order)->create(['status' => $paymentStatus, 'amount' => $amount]);
            $excluded->push($order);
        }
        $snapshots = $excluded->map(fn (Order $order): array => $order->fresh()->getAttributes());
        $this->artisan('orders:cancel-unpaid')->expectsOutput('Pesanan dibatalkan: 3.')->assertSuccessful();
        foreach ([$eligible, $confirmed, $rejected] as $order) {
            $this->assertSame('cancelled', $order->fresh()->status);
            $this->assertSame('Tenggat pembayaran terlewat', $order->fresh()->cancellation_reason);
        }
        $afterFirstRun = $eligible->fresh()->getAttributes();
        $this->artisan('orders:cancel-unpaid')->expectsOutput('Pesanan dibatalkan: 0.')->assertSuccessful();
        $this->assertSame($afterFirstRun, $eligible->fresh()->getAttributes());
        foreach ($excluded as $index => $order) {
            $this->assertSame($snapshots[$index], $order->fresh()->getAttributes());
        }
        $this->travelBack();
    }

    public function test_cancellation_releases_stock_and_exposes_the_reason_only_to_the_owner(): void
    {
        $this->freezeTime();
        $product = Product::factory()->create(['stock' => 2]);
        $order = Order::factory()->create(['status' => 'confirmed', 'payment_due_at' => now()]);
        OrderItem::factory()->for($order)->for($product)->create(['quantity' => 2]);
        $stock = app(StockAvailability::class);
        $start = $order->start_date->toDateString();
        $end = $order->end_date->toDateString();
        $this->assertSame(2, $stock->reserved($product->id, $start, $end));
        $this->artisan('orders:cancel-unpaid')->assertSuccessful();
        $this->assertSame(0, $stock->reserved($product->id, $start, $end));
        $this->assertSame(2, $product->fresh()->stock);
        Sanctum::actingAs($order->user);
        $this->getJson('/api/v1/orders/'.$order->id)->assertOk()->assertJsonPath('data.status', 'cancelled')->assertJsonPath('data.cancellation_reason', 'Tenggat pembayaran terlewat');
        $this->getJson('/api/v1/orders')->assertOk()->assertJsonPath('data.0.cancellation_reason', 'Tenggat pembayaran terlewat');
        Sanctum::actingAs(User::factory()->create());
        $this->getJson('/api/v1/orders/'.$order->id)->assertNotFound();
        $this->travelBack();
    }

    public function test_invalid_configuration_never_cancels_an_order(): void
    {
        $order = Order::factory()->create(['payment_due_at' => now()->subDays(2)]);
        config(['orders.unpaid_cancellation_grace_hours' => 'invalid']);
        $this->artisan('orders:cancel-unpaid')->assertFailed();
        $this->assertSame('pending', $order->fresh()->status);
    }

    public function test_scheduler_registers_the_command_with_overlap_protection(): void
    {
        $event = collect(app(Schedule::class)->events())->first(fn ($event): bool => str_contains($event->command ?? '', 'orders:cancel-unpaid'));
        $this->assertNotNull($event);
        $this->assertSame('* * * * *', $event->expression);
        $this->assertTrue($event->withoutOverlapping);
    }
}

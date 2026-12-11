<?php

namespace Tests\Feature;

use App\Filament\Pages\PaymentSettings;
use App\Filament\Resources\Orders\Pages\ManageOrders;
use App\Filament\Resources\Payments\Pages\ManagePayments;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\Payment;
use App\Models\Product;
use App\Models\User;
use App\Services\OrderStatusService;
use App\Services\PaymentService;
use App\Services\StockAvailability;
use Filament\Facades\Filament;
use Illuminate\Foundation\Testing\LazilyRefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Routing\Middleware\ThrottleRequests;
use Illuminate\Support\Facades\Storage;
use Illuminate\Testing\TestResponse;
use Illuminate\Validation\ValidationException;
use Laravel\Sanctum\Sanctum;
use Livewire\Livewire;
use Symfony\Component\HttpKernel\Exception\HttpException;
use Tests\TestCase;

class TransferPaymentTest extends TestCase
{
    use LazilyRefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->withoutMiddleware(ThrottleRequests::class);
    }

    private function proof(): UploadedFile
    {
        return UploadedFile::fake()->createWithContent('transfer.png', base64_decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+a6XQAAAAASUVORK5CYII='));
    }

    public function test_orders_page_manages_payment_and_rental_status_in_one_place(): void
    {
        $this->actingAs(User::factory()->create(['role' => 'admin']));
        Filament::setCurrentPanel(Filament::getPanel('admin'));
        $order = Order::factory()->create(['total_price' => 100000]);
        $payment = Payment::factory()->for($order)->create(['amount' => 100000]);

        Livewire::test(ManageOrders::class)
            ->callTableAction('approvePayment', $order, data: ['payment_id' => $payment->id])
            ->assertHasNoTableActionErrors();
        $this->assertSame('approved', $payment->fresh()->status);
        $this->assertSame('confirmed', $order->fresh()->status);

        Livewire::test(ManageOrders::class)->callTableAction('handover', $order)->assertHasNoTableActionErrors();
        $this->assertSame('ongoing', $order->fresh()->status);
        Livewire::test(ManageOrders::class)->callTableAction('returnEquipment', $order)->assertHasNoTableActionErrors();
        $this->assertSame('completed', $order->fresh()->status);
    }

    public function test_orders_without_payment_can_be_cancelled_from_orders_page(): void
    {
        $this->actingAs(User::factory()->create(['role' => 'admin']));
        Filament::setCurrentPanel(Filament::getPanel('admin'));
        $order = Order::factory()->create();

        Livewire::test(ManageOrders::class)->assertCanSeeTableRecords([$order])
            ->callTableAction('cancelOrder', $order)->assertHasNoTableActionErrors();

        $this->assertSame('cancelled', $order->fresh()->status);
        $this->assertDatabaseCount('payments', 0);
    }

    public function test_order_payment_action_refuses_a_proof_belonging_to_another_order(): void
    {
        $this->actingAs(User::factory()->create(['role' => 'admin']));
        Filament::setCurrentPanel(Filament::getPanel('admin'));
        $payment = Payment::factory()->create();
        $otherPayment = Payment::factory()->create();

        Livewire::test(ManageOrders::class)->callTableAction('approvePayment', $payment->order,
            data: ['payment_id' => $otherPayment->id])->assertHasTableActionErrors(['payment_id']);

        $this->assertSame('pending', $payment->fresh()->status);
        $this->assertSame('pending', $otherPayment->fresh()->status);
        $this->assertSame('pending', $payment->order->fresh()->status);
        $this->assertSame('pending', $otherPayment->order->fresh()->status);
    }

    public function test_rejecting_payment_from_orders_requires_a_reason_and_keeps_order_pending(): void
    {
        $this->actingAs(User::factory()->create(['role' => 'admin']));
        Filament::setCurrentPanel(Filament::getPanel('admin'));
        $payment = Payment::factory()->create();

        Livewire::test(ManageOrders::class)->callTableAction('rejectPayment', $payment->order,
            data: ['payment_id' => $payment->id, 'review_note' => ''])
            ->assertHasTableActionErrors(['review_note']);
        $this->assertSame('pending', $payment->fresh()->status);

        Livewire::test(ManageOrders::class)->callTableAction('rejectPayment', $payment->order,
            data: ['payment_id' => $payment->id, 'review_note' => 'Nominal transfer tidak sesuai.'])
            ->assertHasNoTableActionErrors();
        $this->assertSame('rejected', $payment->fresh()->status);
        $this->assertSame('pending', $payment->order->fresh()->status);
    }

    private function upload(Order $order, int $amount, string $key = 'payment-request-00001'): TestResponse
    {
        return $this->post('/api/v1/orders/'.$order->id.'/payments', ['amount' => $amount, 'request_key' => $key, 'proof' => $this->proof()], ['Accept' => 'application/json']);
    }

    public function test_dp_then_full_settlement_and_collection_use_verified_money(): void
    {
        Storage::fake('local');
        $user = User::factory()->create();
        $admin = User::factory()->create(['role' => 'admin']);
        $order = Order::factory()->for($user)->create(['total_price' => 300001, 'payment_due_at' => now()->addHours(24)]);
        Sanctum::actingAs($user);
        $this->getJson('/api/v1/orders/'.$order->id)->assertOk()->assertJsonPath('data.can_pay', true)->assertJsonPath('data.minimum_payment', 150001);
        $this->upload($order, 150000)->assertUnprocessable();
        $this->upload($order, 150001)->assertOk()->assertJsonPath('data.payment_status', 'review')->assertJsonPath('data.paid_amount', 0)->assertJsonPath('data.can_pay', false);
        $payment = $order->payments()->firstOrFail();
        Storage::disk('local')->assertExists($payment->proof_path);
        $this->assertStringNotContainsString('proof_path', $this->getJson('/api/v1/orders/'.$order->id)->getContent());
        $this->upload($order, 150001)->assertOk();
        $this->assertDatabaseCount('payments', 1);
        $this->upload($order, 150001, 'another-request-0001')->assertUnprocessable();
        app(PaymentService::class)->review($admin, $payment, 'approved');
        $this->getJson('/api/v1/orders/'.$order->id)->assertJsonPath('data.status', 'confirmed')->assertJsonPath('data.payment_status', 'partial')->assertJsonPath('data.remaining_amount', 150000);
        $notification = $user->notifications()->latest()->firstOrFail();
        $this->assertSame('DP diterima', $notification->data['title']);
        $this->assertSame((string) $order->id, $notification->data['order_id']);
        $this->assertStringContainsString('Rp150.000', $notification->data['message']);
        $this->getJson('/api/v1/notifications/unread-count')->assertOk()->assertJsonPath('unread_count', 1);
        $this->getJson('/api/v1/notifications')->assertOk()->assertJsonPath('data.0.order_id', (string) $order->id);
        $this->patchJson('/api/v1/notifications/'.$notification->id.'/read')->assertOk();
        $this->getJson('/api/v1/notifications/unread-count')->assertJsonPath('unread_count', 0);
        Sanctum::actingAs(User::factory()->create());
        $this->patchJson('/api/v1/notifications/'.$notification->id.'/read')->assertNotFound();
        Sanctum::actingAs($user);
        try {
            app(OrderStatusService::class)->change($admin, $order->fresh(), 'ongoing');
            $this->fail('Unpaid collection must be blocked.');
        } catch (ValidationException $exception) {
            $this->assertArrayHasKey('status', $exception->errors());
        }
        $this->upload($order, 150001, 'settlement-request1')->assertUnprocessable();
        $this->upload($order, 150000, 'settlement-request1')->assertOk();
        app(PaymentService::class)->review($admin, $order->payments()->latest('id')->firstOrFail(), 'approved');
        $this->getJson('/api/v1/orders/'.$order->id)->assertJsonPath('data.payment_status', 'paid')->assertJsonPath('data.paid_amount', 300001)->assertJsonPath('data.remaining_amount', 0);
        $this->assertSame(2, $user->notifications()->count());
        $this->assertTrue($user->notifications()->get()->contains(fn ($notification): bool => str_contains($notification->data['title'], 'siap diambil')));
        $this->assertSame('ongoing', app(OrderStatusService::class)->change($admin, $order->fresh(), 'ongoing')->status);
        $this->assertSame('completed', app(OrderStatusService::class)->change($admin, $order->fresh(), 'completed')->status);
    }

    public function test_full_payment_rejection_retry_and_audit_are_preserved(): void
    {
        Storage::fake('local');
        $order = Order::factory()->create(['payment_due_at' => now()->addDay()]);
        $admin = User::factory()->create(['role' => 'admin']);
        Sanctum::actingAs($order->user);
        $this->upload($order, 100000)->assertOk();
        $payment = $order->payments()->firstOrFail();
        app(PaymentService::class)->review($admin, $payment, 'rejected', 'Nominal tidak terbaca.');
        $this->assertSame('Bukti pembayaran perlu diperbaiki', $order->user->notifications()->firstOrFail()->data['title']);
        $this->getJson('/api/v1/orders/'.$order->id)->assertJsonPath('data.paid_amount', 0)->assertJsonPath('data.can_pay', true)->assertJsonPath('data.payments.0.review_note', 'Nominal tidak terbaca.');
        $this->upload($order, 100000, 'replacement-request1')->assertOk();
        $latest = $order->payments()->latest('id')->firstOrFail();
        app(PaymentService::class)->review($admin, $latest, 'approved');
        $this->assertSame($admin->id, $latest->fresh()->reviewed_by);
        $this->assertDatabaseCount('payments', 2);
        $this->getJson('/api/v1/orders/'.$order->id)->assertJsonPath('data.payment_status', 'paid')->assertJsonPath('data.bank.is_demo', true);
        $this->expectException(ValidationException::class);
        app(PaymentService::class)->review($admin, $latest, 'approved');
    }

    public function test_foreign_orders_invalid_files_and_wrong_amounts_are_rejected(): void
    {
        Storage::fake('local');
        $order = Order::factory()->create();
        Sanctum::actingAs(User::factory()->create());
        $this->upload($order, 100000)->assertNotFound();
        Sanctum::actingAs($order->user);
        $this->upload($order, 100001)->assertUnprocessable();
        $this->post('/api/v1/orders/'.$order->id.'/payments', ['amount' => 100000, 'request_key' => 'invalid-proof-key1', 'proof' => UploadedFile::fake()->create('fake.png', 2, 'text/plain')], ['Accept' => 'application/json'])->assertUnprocessable();
        $this->assertDatabaseCount('payments', 0);
    }

    public function test_expired_hold_releases_stock_but_submitted_proof_holds_stock(): void
    {
        Storage::fake('local');
        $this->freezeTime();
        $product = Product::factory()->create(['stock' => 1]);
        $order = Order::factory()->create(['payment_due_at' => now()->addHour()]);
        OrderItem::factory()->for($order)->for($product)->create(['quantity' => 1]);
        $start = $order->start_date->toDateString();
        $end = $order->end_date->toDateString();
        Sanctum::actingAs($order->user);
        $this->travel(2)->hours();
        $this->assertSame(0, app(StockAvailability::class)->reserved($product->id, $start, $end));
        $this->getJson('/api/v1/orders/'.$order->id)->assertJsonPath('data.payment_status', 'expired')->assertJsonPath('data.can_pay', false);
        $this->upload($order, 50000)->assertUnprocessable();
        $order->update(['payment_due_at' => now()->addHour()]);
        $this->upload($order, 50000)->assertOk();
        $this->travel(2)->hours();
        $this->assertSame(1, app(StockAvailability::class)->reserved($product->id, $start, $end));
        $this->getJson('/api/v1/orders/'.$order->id)->assertJsonPath('data.payment_status', 'review');
    }

    public function test_admin_actions_verify_and_customer_cannot_access_payments_or_proofs(): void
    {
        Storage::fake('local');
        $payment = Payment::factory()->create();
        Storage::disk('local')->put($payment->proof_path, $this->proof()->getContent());
        $customer = User::factory()->create(['role' => 'customer']);
        $this->actingAs($customer)->get('/admin/payments')->assertForbidden();
        $this->get(route('payment.proof', $payment))->assertForbidden();
        $admin = User::factory()->create(['role' => 'admin']);
        $this->actingAs($admin)->get(route('payment.proof', $payment))->assertOk()->assertHeader('Cache-Control', 'no-store, private');
        Filament::setCurrentPanel(Filament::getPanel('admin'));
        Livewire::test(ManagePayments::class)->callTableAction('approve', $payment)->assertHasNoTableActionErrors();
        $this->assertSame('approved', $payment->fresh()->status);
    }

    public function test_partial_payment_cannot_be_cancelled_and_customer_cannot_review(): void
    {
        $payment = Payment::factory()->create(['status' => 'approved']);
        $admin = User::factory()->create(['role' => 'admin']);
        try {
            app(OrderStatusService::class)->change($admin, $payment->order, 'cancelled');
            $this->fail('A paid order needs refund handling.');
        } catch (ValidationException $exception) {
            $this->assertArrayHasKey('status', $exception->errors());
        }
        $this->expectException(HttpException::class);
        app(PaymentService::class)->review(User::factory()->create(['role' => 'customer']), $payment, 'approved');
    }

    public function test_demo_account_cannot_be_enabled_as_a_real_bank_account(): void
    {
        $this->actingAs(User::factory()->create(['role' => 'admin']));
        Filament::setCurrentPanel(Filament::getPanel('admin'));
        Livewire::test(PaymentSettings::class)->set('demo', false)->call('save')->assertHasErrors('accountNumber');
        Livewire::test(PaymentSettings::class)->call('save')->assertHasNoErrors();
        $this->assertTrue(app(PaymentService::class)->bank()['is_demo']);
    }

    public function test_payment_history_is_chronological_even_when_retry_keys_sort_differently(): void
    {
        $order = Order::factory()->create();
        $old = Payment::factory()->for($order)->create(['request_key' => 'zzzz-older-request', 'status' => 'rejected', 'review_note' => 'Gambar tidak jelas.']);
        $new = Payment::factory()->for($order)->create(['request_key' => 'aaaa-newer-request', 'status' => 'approved']);
        Sanctum::actingAs($order->user);
        $this->getJson('/api/v1/orders/'.$order->id)->assertOk()->assertJsonPath('data.payments.0.id', $old->id)
            ->assertJsonPath('data.payments.1.id', $new->id)->assertJsonPath('data.payments.1.status', 'approved');
    }

    public function test_admin_only_sees_status_actions_that_match_verified_payments(): void
    {
        $this->actingAs(User::factory()->create(['role' => 'admin']));
        Filament::setCurrentPanel(Filament::getPanel('admin'));
        $payment = Payment::factory()->create(['status' => 'approved']);
        $payment->order->update(['status' => 'confirmed']);
        $this->assertSame([], OrderStatusService::availableTransitions($payment->order->fresh()));
        Livewire::test(ManageOrders::class)->assertTableActionDoesNotExist('changeStatus');
        Livewire::test(ManagePayments::class)->assertTableActionHidden('handover', $payment);
        $payment->update(['amount' => $payment->order->total_price]);
        $this->assertSame(['ongoing'], OrderStatusService::availableTransitions($payment->order->fresh()));
        Livewire::test(ManagePayments::class)->assertTableActionVisible('handover', $payment);
    }

    public function test_private_proof_requires_login_and_api_requests_keep_json_unauthorized_response(): void
    {
        $payment = Payment::factory()->create();
        $this->get(route('payment.proof', $payment))->assertRedirect('/admin/login');
        $this->getJson(route('payment.proof', $payment))->assertUnauthorized();
        $this->getJson('/api/v1/orders')->assertUnauthorized();
    }

    public function test_admin_can_verify_payment_and_finish_the_rental_from_the_same_payment_page(): void
    {
        $this->actingAs(User::factory()->create(['role' => 'admin']));
        Filament::setCurrentPanel(Filament::getPanel('admin'));
        $order = Order::factory()->create(['total_price' => 100000]);
        $deposit = Payment::factory()->for($order)->create(['amount' => 50000]);

        $page = Livewire::test(ManagePayments::class)
            ->callTableAction('approve', $deposit)->assertHasNoTableActionErrors()
            ->assertTableActionHidden('handover', $deposit)->assertSee('DP diterima')
            ->assertSee('Sisa tagihan: Rp50.000');
        $this->assertSame('confirmed', $order->fresh()->status);

        $settlement = Payment::factory()->for($order)->create(['amount' => 50000]);
        $page->callTableAction('approve', $settlement)->assertHasNoTableActionErrors()
            ->assertTableActionVisible('handover', $settlement)->assertSee('Lunas')
            ->assertTableActionHidden('returnEquipment', $settlement)
            ->callTableAction('handover', $settlement)
            ->assertHasNoTableActionErrors();
        $this->assertSame('ongoing', $order->fresh()->status);

        $page->assertTableActionHidden('handover', $settlement)
            ->assertTableActionVisible('returnEquipment', $settlement)
            ->callTableAction('returnEquipment', $settlement)
            ->assertHasNoTableActionErrors()
            ->assertTableActionHidden('handover', $settlement)
            ->assertTableActionHidden('returnEquipment', $settlement)
            ->assertTableActionHidden('returnEquipment', $deposit);
        $this->assertSame('completed', $order->fresh()->status);
        Livewire::test(ManageOrders::class)->assertTableActionDoesNotExist('changeStatus');
    }

    public function test_rejection_requires_a_reason_and_does_not_enable_equipment_handover(): void
    {
        $this->actingAs(User::factory()->create(['role' => 'admin']));
        Filament::setCurrentPanel(Filament::getPanel('admin'));
        $payment = Payment::factory()->create(['amount' => 100000]);

        $page = Livewire::test(ManagePayments::class)
            ->assertTableActionHidden('handover', $payment)
            ->assertTableActionHidden('returnEquipment', $payment)
            ->callTableAction('reject', $payment, data: ['review_note' => ''])
            ->assertHasTableActionErrors(['review_note' => 'required']);
        $this->assertSame('pending', $payment->fresh()->status);

        $page->call('unmountAction')->callTableAction('reject', $payment, data: ['review_note' => 'Dana belum masuk.'])
            ->assertHasNoTableActionErrors()
            ->assertTableActionHidden('handover', $payment)
            ->assertTableActionHidden('returnEquipment', $payment)
            ->assertTableActionHidden('approve', $payment)
            ->assertTableActionHidden('reject', $payment);
        $this->assertSame('rejected', $payment->fresh()->status);
        $this->assertSame('Dana belum masuk.', $payment->fresh()->review_note);
        $this->assertSame('pending', $payment->order->fresh()->status);
    }
}

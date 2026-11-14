<?php

namespace Tests\Feature;

use App\Filament\Pages\Calendar;
use App\Filament\Pages\Contacts;
use App\Filament\Pages\DataTable;
use App\Filament\Pages\Favorites;
use App\Filament\Pages\Inbox;
use App\Filament\Pages\Invoices;
use App\Filament\Pages\Pricing;
use App\Filament\Pages\ProductStock;
use App\Filament\Pages\Settings;
use App\Filament\Pages\Team;
use App\Filament\Pages\Todo;
use App\Filament\Pages\UiElements;
use App\Filament\Resources\Products\Pages\ManageProducts;
use App\Models\BusinessSetting;
use App\Models\Contact;
use App\Models\InternalMessage;
use App\Models\MailboxEntry;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\Product;
use App\Models\Task;
use App\Models\User;
use Filament\Facades\Filament;
use Illuminate\Foundation\Testing\LazilyRefreshDatabase;
use Livewire\Livewire;
use Tests\TestCase;

class WorkspaceTest extends TestCase
{
    use LazilyRefreshDatabase;

    private function signIn(string $role = 'admin'): User
    {
        $user = User::factory()->create(['role' => $role]);
        $this->actingAs($user);
        Filament::setCurrentPanel(Filament::getPanel('admin'));

        return $user;
    }

    public function test_every_workspace_page_renders_and_customer_cannot_access_it(): void
    {
        $this->signIn();
        foreach ([Favorites::class, Inbox::class, ProductStock::class, Pricing::class, Calendar::class, Todo::class, Contacts::class, Invoices::class, UiElements::class, Team::class, DataTable::class, Settings::class] as $page) {
            $this->get($page::getUrl())->assertOk()->assertSee('cw-page', false);
        }
        $this->signIn('customer');
        foreach ([Favorites::class, Inbox::class, ProductStock::class, Pricing::class, Calendar::class, Todo::class, Contacts::class, Invoices::class, UiElements::class, Team::class, DataTable::class, Settings::class] as $page) {
            $this->get($page::getUrl())->assertForbidden();
        }
    }

    public function test_favorites_are_private_persist_and_can_be_toggled_from_products(): void
    {
        $owner = $this->signIn();
        $product = Product::factory()->create(['name' => 'Alat favorit pengujian']);
        Livewire::test(Pricing::class)->call('toggleFavorite', $product->id)->assertSee($product->name);
        $this->assertDatabaseHas('favorites', ['user_id' => $owner->id, 'product_id' => $product->id]);
        Livewire::test(Favorites::class)->assertSee($product->name);
        $this->signIn('staff');
        Livewire::test(Favorites::class)->assertDontSee($product->name);
        $this->actingAs($owner);
        Livewire::test(ManageProducts::class)->callTableAction('favorite', $product);
        $this->assertDatabaseMissing('favorites', ['user_id' => $owner->id, 'product_id' => $product->id]);
    }

    public function test_task_crud_validates_and_is_scoped_to_owner(): void
    {
        $owner = $this->signIn();
        Livewire::test(Todo::class)->call('openForm')->call('saveForm')->assertHasErrors(['form.title' => 'required'])
            ->set('form', ['title' => 'Periksa alat', 'due_date' => ''])->call('saveForm')->assertHasNoErrors();
        $task = Task::query()->firstOrFail();
        $this->assertNull($task->due_date);
        Livewire::test(Todo::class)->call('toggleTask', $task->id, 'is_completed')->call('toggleTask', $task->id, 'is_starred')
            ->call('openForm', $task->id)->set('form.title', 'Periksa tenda')->call('saveForm')->assertHasNoErrors();
        $this->assertTrue($task->fresh()->is_completed);
        $this->assertTrue($task->fresh()->is_starred);
        $this->signIn('staff');
        Livewire::test(Todo::class)->assertDontSee('Periksa tenda')->call('openForm', $task->id)->assertNotFound();
        Livewire::test(Todo::class)->call('toggleTask', $task->id, 'is_completed')->assertNotFound();
        Livewire::test(Todo::class)->call('deleteRecord', $task->id)->assertNotFound();
        $this->actingAs($owner);
        Livewire::test(Todo::class)->call('deleteRecord', $task->id)->assertHasNoErrors();
        $this->assertModelMissing($task);
    }

    public function test_contact_crud_and_pagination_search(): void
    {
        $this->signIn('staff');
        Livewire::test(Contacts::class)->call('openForm')->set('form', ['name' => 'Pemasok pengujian', 'email' => 'invalid'])->call('saveForm')->assertHasErrors(['form.email' => 'email'])
            ->set('form.email', 'supplier@example.test')->call('saveForm')->assertHasNoErrors();
        $contact = Contact::query()->firstOrFail();
        Livewire::test(Contacts::class)->call('openForm', $contact->id)->set('form.company', 'Mitra pengujian')->call('saveForm')->assertSee('Mitra pengujian');
        foreach (range(1, 13) as $number) {
            Contact::factory()->create(['name' => 'Kontak pengujian '.$number]);
        }
        $list = Livewire::test(Contacts::class);
        $this->assertSame(14, $list->get('rows')->total());
        $this->assertCount(12, $list->get('rows')->items());
        $list->call('nextPage');
        $this->assertSame(2, $list->get('rows')->currentPage());
        $this->assertCount(2, $list->get('rows')->items());
        $list->set('search', 'Pemasok pengujian')->assertSee('Mitra pengujian');
        $this->assertSame(1, $list->get('rows')->total());
        $this->assertSame(1, $list->get('rows')->currentPage());
        $list->call('deleteRecord', $contact->id);
        $this->assertModelMissing($contact);
    }

    public function test_internal_messages_create_both_mailboxes_and_reject_customer_recipient(): void
    {
        $sender = $this->signIn();
        $recipient = User::factory()->create(['role' => 'staff']);
        $customer = User::factory()->create(['role' => 'customer']);
        Livewire::test(Inbox::class)->call('openForm')->set('form', ['recipient_id' => $customer->id, 'subject' => 'Persiapan alat', 'body' => '<script>pesan literal</script>'])
            ->call('saveForm')->assertHasErrors(['form.recipient_id' => 'exists'])
            ->set('form.recipient_id', $recipient->id)->call('saveForm')->assertHasNoErrors();
        $message = InternalMessage::query()->firstOrFail();
        $this->assertDatabaseCount('mailbox_entries', 2);
        $this->actingAs($recipient);
        $entry = MailboxEntry::query()->where('user_id', $recipient->id)->firstOrFail();
        Livewire::test(Inbox::class)->set('filter', 'unread')->assertSee('Persiapan alat')->call('openMessage', $entry->id)->assertSee('&lt;script&gt;pesan literal&lt;/script&gt;', false);
        $this->assertNotNull($entry->fresh()->read_at);
        Livewire::test(Inbox::class)->call('updateMessage', $entry->id, 'star')->call('updateMessage', $entry->id, 'archive')->set('filter', 'archived')->assertSee('Persiapan alat');
        $this->assertTrue($entry->fresh()->is_starred);
        $this->assertNotNull($entry->fresh()->archived_at);
        $this->assertNull(MailboxEntry::query()->where('user_id', $sender->id)->first()->archived_at);
        $this->signIn('staff');
        Livewire::test(Inbox::class)->assertDontSee($message->subject)->call('openMessage', $entry->id)->assertNotFound();
        Livewire::test(Inbox::class)->call('updateMessage', $entry->id, 'unread')->assertNotFound();
    }

    public function test_stock_and_pricing_use_applied_dates_and_calendar_links_to_real_order(): void
    {
        $this->signIn();
        $product = Product::factory()->create(['name' => 'Tenda hitung pengujian', 'stock' => 5, 'price_per_day' => 75000]);
        $order = Order::factory()->create(['start_date' => '2026-11-12', 'end_date' => '2026-11-14', 'status' => 'confirmed']);
        OrderItem::factory()->create(['order_id' => $order->id, 'product_id' => $product->id, 'quantity' => 2]);
        $stock = Livewire::test(ProductStock::class)->set('startDate', '2026-11-12')->set('endDate', '2026-11-11')->call('applyDates')->assertHasErrors(['endDate']);
        $stock->set('endDate', '2026-11-14')->call('applyDates')->assertHasNoErrors();
        $this->assertSame(2, $stock->instance()->reserved($product->id));
        Livewire::test(Pricing::class)->set('startDate', '2026-11-12')->set('endDate', '2026-11-14')->call('applyDates')->assertSee('225.000');
        Livewire::test(Calendar::class)->set('month', '2026-11')->assertSee($order->order_number)->call('moveMonth', 1)->assertSet('month', '2026-12');
    }

    public function test_settings_are_admin_only_and_invoice_uses_snapshot_not_current_price(): void
    {
        $admin = $this->signIn();
        BusinessSetting::factory()->create(['id' => 5, 'name' => 'Baris lain untuk pengujian nomor otomatis']);
        Livewire::test(Settings::class)->set('form', ['name' => 'CAMPNESIA pengujian', 'invoice_footer' => 'Kembalikan alat tepat waktu.'])->call('saveForm')->assertHasNoErrors();
        $this->assertSame('CAMPNESIA pengujian', BusinessSetting::query()->findOrFail(1)->name);
        Livewire::test(Settings::class)->assertSet('form.name', 'CAMPNESIA pengujian');
        $this->assertSame('Baris lain untuk pengujian nomor otomatis', BusinessSetting::query()->findOrFail(5)->name);
        $product = Product::factory()->create(['price_per_day' => 900000]);
        $order = Order::factory()->create(['total_price' => 150000]);
        OrderItem::factory()->create(['order_id' => $order->id, 'product_id' => $product->id, 'product_name' => 'Nama snapshot pengujian', 'price' => 50000, 'quantity' => 1, 'rental_days' => 3, 'subtotal' => 150000]);
        Livewire::test(Invoices::class)->call('selectInvoice', $order->id)->assertSee('CAMPNESIA pengujian')->assertSee('Nama snapshot pengujian')->assertSee('150.000')->assertSee('50.000')->assertSee('bukan bukti pembayaran');
        $this->signIn('staff');
        $this->get(Settings::getUrl())->assertForbidden();
        Livewire::test(Settings::class)->assertForbidden();
        Livewire::test(Team::class)->assertSee($admin->name)->assertDontSee('Kelola anggota tim');
    }

    public function test_logout_invalidates_authenticated_session(): void
    {
        $this->signIn();
        $this->post('/admin/logout')->assertRedirect();
        $this->assertGuest();
        $this->get('/admin/favorites')->assertRedirect('/admin/login');
    }

    public function test_mutating_actions_cannot_be_invoked_on_other_modules(): void
    {
        $this->signIn();
        Livewire::test(UiElements::class)->call('saveForm')->assertForbidden();
        Livewire::test(UiElements::class)->call('deleteRecord', 1)->assertForbidden();
        Livewire::test(UiElements::class)->call('openMessage', 1)->assertForbidden();
        Livewire::test(UiElements::class)->call('toggleFavorite', 1)->assertForbidden();
        Livewire::test(UiElements::class)->call('toggleTask', 1, 'user_id')->assertForbidden();
    }
}

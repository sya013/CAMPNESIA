<?php

namespace App\Filament\Pages;

use App\Models\BusinessSetting;
use App\Models\Contact;
use App\Models\Favorite;
use App\Models\InternalMessage;
use App\Models\MailboxEntry;
use App\Models\Order;
use App\Models\Product;
use App\Models\Task;
use App\Models\User;
use App\Services\StockAvailability;
use Carbon\CarbonImmutable;
use Filament\Facades\Filament;
use Filament\Pages\Page;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;
use Livewire\Attributes\Computed;
use Livewire\Attributes\Locked;
use Livewire\WithPagination;

abstract class WorkspacePage extends Page
{
    use WithPagination;

    public const MODULE = '';

    protected string $view = 'filament.pages.workspace';

    public string $search = '';

    public string $filter = 'all';

    public string $sort = 'newest';

    public string $startDate = '';

    public string $endDate = '';

    #[Locked]
    public string $appliedStart = '';

    #[Locked]
    public string $appliedEnd = '';

    public string $month = '';

    public array $form = [];

    #[Locked]
    public ?int $editingId = null;

    #[Locked]
    public ?int $selectedId = null;

    public bool $showForm = false;

    public bool $demoToggle = false;

    public string $demoStatus = 'pending';

    #[Locked]
    public ?string $notice = null;

    public static function canAccess(): bool
    {
        return auth()->user()?->canAccessPanel(Filament::getPanel('admin')) ?? false;
    }

    protected function guard(): void
    {
        abort_unless(static::canAccess(), 403);
    }

    public function mount(): void
    {
        $this->guard();
        $this->startDate = $this->endDate = $this->appliedStart = $this->appliedEnd = today()->toDateString();
        $this->month = today()->format('Y-m');
        if (static::MODULE === 'settings') {
            $this->form = BusinessSetting::query()->find(1)?->only(['name', 'email', 'phone', 'address', 'invoice_footer', 'pickup_address', 'operating_hours', 'pickup_notes', 'admin_contact'])
                ?? ['name' => 'CAMPNESIA', 'email' => '', 'phone' => '', 'address' => '', 'invoice_footer' => '', 'pickup_address' => null, 'operating_hours' => null, 'pickup_notes' => null, 'admin_contact' => null];
        }
    }

    public function updatedSearch(): void
    {
        $this->resetPage();
    }

    public function updatedFilter(): void
    {
        $this->resetPage();
        $this->selectedId = null;
    }

    public function updatedSort(): void
    {
        $this->resetPage();
    }

    public function showDemoNotice(): void
    {
        $this->guard();
        $this->notice = 'Contoh notifikasi berhasil. Data operasional tidak berubah.';
    }

    public function applyDates(): void
    {
        $this->guard();
        $this->validate(['startDate' => 'required|date_format:Y-m-d|after_or_equal:2000-01-01|before:2100-01-01', 'endDate' => 'required|date_format:Y-m-d|after_or_equal:startDate|before:2100-01-01']);
        $this->appliedStart = $this->startDate;
        $this->appliedEnd = $this->endDate;
        $this->resetPage();
    }

    #[Computed]
    public function rows(): LengthAwarePaginator
    {
        $this->guard();
        $term = mb_substr($this->search, 0, 200);
        $query = match (static::MODULE) {
            'favorites', 'stock', 'pricing' => Product::query()->with('category')
                ->when(static::MODULE === 'favorites', fn ($q) => $q->whereIn('id', Favorite::query()->where('user_id', auth()->id())->select('product_id')))
                ->when($term !== '', fn ($q) => $q->where('name', 'like', '%'.$term.'%'))
                ->when(in_array($this->filter, ['active', 'inactive'], true), fn ($q) => $q->where('is_active', $this->filter === 'active')),
            'todo' => Task::query()->where('user_id', auth()->id())
                ->when($term !== '', fn ($q) => $q->where('title', 'like', '%'.$term.'%'))
                ->when(in_array($this->filter, ['open', 'done'], true), fn ($q) => $q->where('is_completed', $this->filter === 'done'))
                ->when($this->filter === 'starred', fn ($q) => $q->where('is_starred', true)),
            'contacts' => Contact::query()->when($term !== '', fn ($q) => $q->where(fn ($q) => $q->where('name', 'like', '%'.$term.'%')->orWhere('company', 'like', '%'.$term.'%')->orWhere('email', 'like', '%'.$term.'%'))),
            'team' => User::query()->whereIn('role', ['admin', 'staff'])->when($term !== '', fn ($q) => $q->where('name', 'like', '%'.$term.'%')),
            'inbox' => MailboxEntry::query()->where('user_id', auth()->id())->with('message.sender', 'message.recipient')
                ->when($this->filter === 'archived', fn ($q) => $q->whereNotNull('archived_at'), fn ($q) => $q->whereNull('archived_at'))
                ->when(in_array($this->filter, ['received', 'sent'], true), fn ($q) => $q->where('folder', $this->filter))
                ->when($this->filter === 'unread', fn ($q) => $q->where('folder', 'received')->whereNull('read_at'))
                ->when($this->filter === 'starred', fn ($q) => $q->where('is_starred', true))
                ->when($term !== '', fn ($q) => $q->whereHas('message', fn ($q) => $q->where('subject', 'like', '%'.$term.'%'))),
            default => Order::query()->with('user')
                ->when($term !== '', fn ($q) => $q->where('order_number', 'like', '%'.$term.'%'))
                ->when(array_key_exists($this->filter, Order::STATUSES), fn ($q) => $q->where('status', $this->filter)),
        };
        $column = in_array(static::MODULE, ['favorites', 'stock', 'pricing', 'contacts', 'team'], true) ? 'name' : (static::MODULE === 'todo' ? 'title' : 'id');

        return $query->orderBy($this->sort === 'name' ? $column : 'id', $this->sort === 'oldest' || $this->sort === 'name' ? 'asc' : 'desc')->paginate(12);
    }

    public function reserved(int $productId): int
    {
        $this->guard();

        return app(StockAvailability::class)->reserved($productId, $this->appliedStart, $this->appliedEnd);
    }

    public function toggleFavorite(int $productId): void
    {
        $this->guard();
        abort_unless(in_array(static::MODULE, ['favorites', 'pricing', 'stock'], true), 403);
        Product::query()->findOrFail($productId);
        $favorite = Favorite::query()->where('user_id', auth()->id())->where('product_id', $productId)->first();
        if ($favorite) {
            $favorite->delete();
        } else {
            Favorite::query()->firstOrCreate(['user_id' => auth()->id(), 'product_id' => $productId]);
        }
        $this->notice = $favorite ? __('admin.favorite_removed') : __('admin.favorite_added');
        unset($this->rows);
    }

    public function openForm(?int $id = null): void
    {
        $this->guard();
        abort_unless(in_array(static::MODULE, ['todo', 'contacts', 'inbox'], true), 403);
        $this->resetValidation();
        $this->editingId = $id;
        $this->form = [];
        if ($id !== null) {
            abort_unless(static::MODULE !== 'inbox', 403);
            $record = static::MODULE === 'todo' ? Task::query()->where('user_id', auth()->id())->findOrFail($id) : Contact::query()->findOrFail($id);
            $this->form = $record->only(static::MODULE === 'todo' ? ['title'] : ['name', 'company', 'email', 'phone', 'address', 'notes']);
            if (static::MODULE === 'todo') {
                $this->form['due_date'] = $record->due_date?->toDateString();
            }
        }
        $this->showForm = true;
    }

    public function closeForm(): void
    {
        $this->showForm = false;
        $this->editingId = null;
        $this->form = [];
        $this->resetValidation();
    }

    public function saveForm(): void
    {
        $this->guard();
        abort_unless(in_array(static::MODULE, ['todo', 'contacts', 'inbox', 'settings'], true), 403);
        $rules = match (static::MODULE) {
            'todo' => ['form.title' => 'required|string|max:255', 'form.due_date' => 'nullable|date_format:Y-m-d'],
            'contacts' => ['form.name' => 'required|string|max:255', 'form.company' => 'nullable|string|max:255', 'form.email' => 'nullable|email|max:255', 'form.phone' => 'nullable|string|max:30', 'form.address' => 'nullable|string|max:2000', 'form.notes' => 'nullable|string|max:5000'],
            'inbox' => ['form.recipient_id' => ['required', 'integer', Rule::exists('users', 'id')->whereIn('role', ['admin', 'staff'])->whereNot('id', auth()->id())], 'form.subject' => 'required|string|max:255', 'form.body' => 'required|string|max:10000'],
            'settings' => ['form.name' => 'required|string|max:255', 'form.email' => 'nullable|email|max:255', 'form.phone' => 'nullable|string|max:30', 'form.address' => 'nullable|string|max:2000', 'form.invoice_footer' => 'nullable|string|max:2000', 'form.pickup_address' => 'nullable|string|max:2000', 'form.operating_hours' => 'nullable|string|max:2000', 'form.pickup_notes' => 'nullable|string|max:2000', 'form.admin_contact' => 'nullable|string|max:255'],
        };
        $data = $this->validate($rules)['form'];
        foreach ($data as $key => $value) {
            if (is_string($value) && trim($value) === '') {
                $data[$key] = null;
            }
        }
        if (static::MODULE === 'todo') {
            $record = $this->editingId ? Task::query()->where('user_id', auth()->id())->findOrFail($this->editingId) : new Task(['user_id' => auth()->id()]);
            $record->fill($data)->save();
        } elseif (static::MODULE === 'contacts') {
            $record = $this->editingId ? Contact::query()->findOrFail($this->editingId) : new Contact(['created_by' => auth()->id()]);
            $record->fill($data)->save();
        } elseif (static::MODULE === 'settings') {
            abort_unless(auth()->user()->role === 'admin', 403);
            BusinessSetting::query()->upsert([['id' => 1, ...$data]], ['id'], array_keys($data));
        } else {
            DB::transaction(function () use ($data): void {
                $message = InternalMessage::query()->create(['sender_id' => auth()->id(), ...$data]);
                MailboxEntry::query()->create(['user_id' => auth()->id(), 'internal_message_id' => $message->id, 'folder' => 'sent', 'read_at' => now()]);
                MailboxEntry::query()->create(['user_id' => $data['recipient_id'], 'internal_message_id' => $message->id, 'folder' => 'received']);
            });
        }
        if (static::MODULE !== 'settings') {
            $this->closeForm();
        }
        $this->notice = static::MODULE === 'inbox' ? 'Pesan internal telah dikirim.' : 'Perubahan telah disimpan.';
        unset($this->rows);
    }

    public function toggleTask(int $id, string $field): void
    {
        $this->guard();
        abort_unless(static::MODULE === 'todo' && in_array($field, ['is_completed', 'is_starred'], true), 403);
        $task = Task::query()->where('user_id', auth()->id())->findOrFail($id);
        $task->update([$field => ! $task->{$field}]);
        unset($this->rows);
    }

    public function deleteRecord(int $id): void
    {
        $this->guard();
        abort_unless(in_array(static::MODULE, ['todo', 'contacts'], true), 403);
        $record = static::MODULE === 'todo' ? Task::query()->where('user_id', auth()->id())->findOrFail($id) : Contact::query()->findOrFail($id);
        $record->delete();
        $this->notice = 'Data telah dihapus.';
        unset($this->rows);
    }

    public function openMessage(int $id): void
    {
        $this->guard();
        abort_unless(static::MODULE === 'inbox', 403);
        $entry = MailboxEntry::query()->where('user_id', auth()->id())->findOrFail($id);
        if ($entry->read_at === null) {
            $entry->update(['read_at' => now()]);
        }
        $this->selectedId = $id;
        unset($this->rows);
    }

    public function updateMessage(int $id, string $action): void
    {
        $this->guard();
        abort_unless(static::MODULE === 'inbox' && in_array($action, ['star', 'archive', 'unread'], true), 403);
        $entry = MailboxEntry::query()->where('user_id', auth()->id())->findOrFail($id);
        $entry->update(match ($action) {
            'star' => ['is_starred' => ! $entry->is_starred],
            'archive' => ['archived_at' => $entry->archived_at ? null : now()],
            'unread' => ['read_at' => null],
        });
        $this->selectedId = null;
        unset($this->rows);
    }

    #[Computed]
    public function selectedMessage(): ?MailboxEntry
    {
        $this->guard();

        return static::MODULE === 'inbox' && $this->selectedId ? MailboxEntry::query()->where('user_id', auth()->id())->with('message.sender', 'message.recipient')->findOrFail($this->selectedId) : null;
    }

    public function selectInvoice(int $id): void
    {
        $this->guard();
        abort_unless(static::MODULE === 'invoices', 403);
        Order::query()->findOrFail($id);
        $this->selectedId = $id;
    }

    #[Computed]
    public function invoice(): ?Order
    {
        $this->guard();

        return static::MODULE === 'invoices' && $this->selectedId ? Order::query()->with('user', 'items.product')->findOrFail($this->selectedId) : null;
    }

    public function moveMonth(int $direction): void
    {
        $this->guard();
        $this->validate(['month' => 'required|date_format:Y-m|after_or_equal:2000-01|before:2100-01']);
        $this->month = CarbonImmutable::createFromFormat('!Y-m', $this->month)->addMonths(max(-1, min(1, $direction)))->format('Y-m');
    }

    #[Computed]
    public function calendarDays(): array
    {
        $this->guard();
        $month = preg_match('/^20\d{2}-(0[1-9]|1[0-2])$/', $this->month) ? $this->month : today()->format('Y-m');
        $first = CarbonImmutable::createFromFormat('!Y-m', $month)->startOfWeek();
        $last = CarbonImmutable::createFromFormat('!Y-m', $month)->endOfMonth()->endOfWeek();
        $orders = Order::query()->with('user')->whereIn('status', ['confirmed', 'ongoing'])
            ->where(fn ($q) => $q->whereBetween('start_date', [$first->toDateString(), $last->toDateString()])->orWhereBetween('end_date', [$first->toDateString(), $last->toDateString()]))->get();
        $days = [];
        for ($date = $first; $date <= $last; $date = $date->addDay()) {
            $days[] = ['date' => $date, 'events' => $orders->filter(fn ($order) => $order->start_date->isSameDay($date) || $order->end_date->isSameDay($date))];
        }

        return $days;
    }
}

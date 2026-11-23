<?php

namespace App\Filament\Pages;

use App\Filament\Resources\Products\ProductResource;
use App\Filament\TablePresentation;
use App\Models\MailboxEntry;
use App\Models\Order;
use App\Models\Product;
use Filament\Actions\Action;
use Filament\Actions\ActionGroup;
use Filament\Tables\Columns\Column;
use Filament\Tables\Columns\ImageColumn;
use Filament\Tables\Concerns\InteractsWithTable;
use Filament\Tables\Contracts\HasTable;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\QueryException;
use Livewire\Attributes\Locked;
use Throwable;

abstract class WorkspaceTablePage extends WorkspacePage implements HasTable
{
    use InteractsWithTable {
        updatedTableSearch as protected updateTableSearchState;
        updatedTableFilters as protected updateTableFilterState;
        resetPage as protected resetTablePage;
        setPage as protected setTablePage;
    }

    #[Locked]
    public bool $dataError = false;

    /** @var array<string, array<int, int>> */
    private array $stockReservations = [];

    public function reserved(int $productId): int
    {
        $period = $this->appliedStart.':'.$this->appliedEnd;

        return $this->stockReservations[$period][$productId] ??= parent::reserved($productId);
    }

    public function resetPage(mixed $pageName = null): void
    {
        $this->resetTablePage($pageName);
    }

    public function setPage(mixed $page, mixed $pageName = null): void
    {
        $this->setTablePage($page, $pageName);
        unset($this->rows);
        $this->flushCachedTableRecords();
    }

    public function toggleFavorite(int $productId): void
    {
        parent::toggleFavorite($productId);
        $this->flushCachedTableRecords();
    }

    public function openMessage(int $id): void
    {
        parent::openMessage($id);
        $this->flushCachedTableRecords();
    }

    public function updateMessage(int $id, string $action): void
    {
        parent::updateMessage($id, $action);
        $this->flushCachedTableRecords();
    }

    public function updatedTableSearch(): void
    {
        $this->search = $this->getTableSearch() ?? '';
        unset($this->rows);
        $this->updateTableSearchState();
    }

    public function updatedTableFilters(): void
    {
        $this->filter = $this->tableFilters['status']['value'] ?? 'all';
        $this->sort = $this->tableFilters['order']['value'] ?? 'newest';
        $this->selectedId = null;
        unset($this->rows);
        $this->updateTableFilterState();
    }

    public function tableRows(): LengthAwarePaginator
    {
        $this->dataError = false;
        try {
            return $this->rows;
        } catch (QueryException $exception) {
            report($exception);
            $this->dataError = true;

            return new \Illuminate\Pagination\LengthAwarePaginator([], 0, 12);
        }
    }

    public function exception(Throwable $e, \Closure $stopPropagation): void
    {
        if ($e instanceof QueryException) {
            report($e);
            $this->addError('data', 'Data belum dapat diproses. Periksa koneksi database, lalu coba lagi.');
            $stopPropagation();
        }
    }

    public function table(Table $table): Table
    {
        $filters = match (static::MODULE) {
            'favorites', 'stock' => ['all' => 'Semua produk', 'active' => 'Aktif', 'inactive' => 'Nonaktif'],
            'inbox' => ['all' => 'Semua pesan', 'received' => 'Diterima', 'sent' => 'Terkirim', 'unread' => 'Belum dibaca', 'starred' => 'Ditandai', 'archived' => 'Arsip'],
            default => ['all' => 'Semua status', ...Order::STATUSES],
        };
        $heading = match (static::MODULE) {
            'favorites' => 'Belum ada produk favorit',
            'stock' => 'Belum ada produk',
            'inbox' => 'Belum ada pesan',
            default => 'Belum ada pesanan',
        };
        $description = match (static::MODULE) {
            'favorites' => 'Tandai bintang pada produk untuk menyimpannya di sini.',
            'stock' => 'Produk yang ditambahkan akan muncul di sini.',
            'inbox' => 'Pesan internal dari anggota tim akan muncul di sini.',
            default => 'Invoice tersedia setelah pesanan dibuat.',
        };

        return TablePresentation::configure($table, $heading, $description)
            ->records(fn (): LengthAwarePaginator => $this->tableRows())
            ->paginated([12])->defaultPaginationPageOption(12)
            ->searchable()->searchPlaceholder(static::MODULE === 'inbox' ? 'Cari subjek pesan' : (static::MODULE === 'invoices' ? 'Cari nomor pesanan' : 'Cari nama produk'))
            ->filters([
                SelectFilter::make('status')->label('Filter')->options($filters)->default('all')->selectablePlaceholder(false),
                SelectFilter::make('order')->label('Urutan')->options(['newest' => 'Terbaru', 'oldest' => 'Terlama', ...(static::MODULE === 'inbox' ? [] : ['name' => static::MODULE === 'invoices' ? 'Nomor ID' : 'Nama'])])->default('newest')->selectablePlaceholder(false),
            ])->deferFilters(false)
            ->columns($this->workspaceColumns())->recordActions($this->workspaceActions())
            ->emptyStateHeading(fn (): string => $this->dataError ? 'Data belum dapat dimuat' : ($this->search !== '' || $this->filter !== 'all' ? 'Tidak ada hasil yang sesuai' : $heading))
            ->emptyStateDescription(fn (): string => $this->dataError ? 'Periksa koneksi database, lalu pilih Coba lagi.' : ($this->search !== '' || $this->filter !== 'all' ? 'Coba kata pencarian lain atau kembalikan filter ke semua.' : $description))
            ->emptyStateActions(static::MODULE === 'favorites' ? [Action::make('openProducts')->label('Buka Produk')->url(ProductResource::getUrl())] : []);
    }

    /** @return array<Column> */
    protected function workspaceColumns(): array
    {
        if (in_array(static::MODULE, ['favorites', 'stock'], true)) {
            return [
                ImageColumn::make('image')->label('Gambar')->disk('public')->imageWidth(48)->imageHeight(48)->square()
                    ->placeholder(TablePresentation::EMPTY)->alt(fn (Product $record): string => $record->name)
                    ->extraImgAttributes(['style' => 'object-fit: cover', 'width' => 48, 'height' => 48]),
                TablePresentation::text('name')->label('Produk'),
                TablePresentation::text('category.name')->label('Kategori'),
                TablePresentation::text('price_per_day')->label('Tarif/hari')->formatStateUsing(fn (mixed $state): string => TablePresentation::rupiah($state)),
                TablePresentation::text('stock')->label('Stok fisik')->badge()
                    ->color(fn (int $state): string => $state <= TablePresentation::LOW_STOCK_THRESHOLD ? 'warning' : 'gray')
                    ->formatStateUsing(fn (int $state): string => $state <= TablePresentation::LOW_STOCK_THRESHOLD ? $state.' · Stok rendah' : (string) $state),
                ...(static::MODULE === 'stock' ? [
                    TablePresentation::text('reserved')->label('Reservasi tertinggi')->state(fn (Product $record): int => $this->reserved($record->id)),
                    TablePresentation::text('available')->label('Tersedia')->state(fn (Product $record): int => max(0, $record->stock - $this->reserved($record->id))),
                ] : []),
                TablePresentation::active()->sortable(false),
            ];
        }
        if (static::MODULE === 'inbox') {
            return [
                TablePresentation::text('message.subject')->label('Subjek'),
                TablePresentation::text('participant')->label('Dari / kepada')->state(fn (MailboxEntry $record): string => $record->folder === 'received' ? 'Dari: '.($record->message->sender?->name ?? 'Akun dihapus') : 'Kepada: '.($record->message->recipient?->name ?? 'Akun dihapus')),
                TablePresentation::text('created_at')->label('Tanggal')->formatStateUsing(fn (mixed $state): string => TablePresentation::date($state)),
                TablePresentation::text('read_at')->label('Status baca')->state(fn (MailboxEntry $record): string => $record->read_at ? 'Dibaca' : 'Belum dibaca')->badge()
                    ->color(fn (string $state): string => $state === 'Belum dibaca' ? 'warning' : 'gray'),
                TablePresentation::text('is_starred')->label('Tanda')->state(fn (MailboxEntry $record): ?string => $record->is_starred ? 'Ditandai' : null)->badge()->color('warning'),
                TablePresentation::text('folder')->label('Folder')->formatStateUsing(fn (string $state): string => $state === 'sent' ? 'Terkirim' : 'Diterima'),
            ];
        }

        return [
            TablePresentation::text('order_number')->label('Nomor pesanan'),
            TablePresentation::text('user.name')->label('Pelanggan'),
            TablePresentation::text('start_date')->label('Mulai')->formatStateUsing(fn (mixed $state): string => TablePresentation::date($state)),
            TablePresentation::text('end_date')->label('Selesai')->formatStateUsing(fn (mixed $state): string => TablePresentation::date($state)),
            TablePresentation::text('total_price')->label('Total')->formatStateUsing(fn (mixed $state): string => TablePresentation::rupiah($state)),
            TablePresentation::text('status')->label('Status')->badge()->formatStateUsing(fn (string $state): string => Order::STATUSES[$state])
                ->color(fn (string $state): string => match ($state) {
                    'pending' => 'warning', 'completed' => 'success', 'cancelled' => 'danger', default => 'primary'
                }),
        ];
    }

    /** @return array<Action|ActionGroup> */
    protected function workspaceActions(): array
    {
        return match (static::MODULE) {
            'favorites' => [
                Action::make('viewProduct')->label('Lihat')->url(fn (Product $record): string => ProductResource::getUrl('index', ['search' => $record->name])),
                TablePresentation::actions([Action::make('removeFavorite')->label('Hapus favorit')->action(fn (Product $record) => $this->toggleFavorite($record->id))]),
            ],
            'stock' => [Action::make('viewProduct')->label('Lihat')->url(fn (Product $record): string => ProductResource::getUrl('index', ['search' => $record->name]))],
            'inbox' => [
                Action::make('read')->label('Lihat')->action(fn (MailboxEntry $record) => $this->openMessage($record->id)),
                TablePresentation::actions([
                    Action::make('star')->label(fn (MailboxEntry $record): string => $record->is_starred ? 'Lepas tanda' : 'Tandai')->action(fn (MailboxEntry $record) => $this->updateMessage($record->id, 'star')),
                    Action::make('archive')->label(fn (MailboxEntry $record): string => $record->archived_at ? 'Pulihkan' : 'Arsipkan')->action(fn (MailboxEntry $record) => $this->updateMessage($record->id, 'archive')),
                    Action::make('unread')->label('Belum dibaca')->visible(fn (MailboxEntry $record): bool => $record->folder === 'received')->action(fn (MailboxEntry $record) => $this->updateMessage($record->id, 'unread')),
                ]),
            ],
            default => [Action::make('invoice')->label('Lihat')->action(fn (Order $record) => $this->selectInvoice($record->id))],
        };
    }
}

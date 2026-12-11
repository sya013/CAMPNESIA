<?php

namespace App\Filament\Resources\Orders;

use App\Filament\Resources\Orders\Pages\ManageOrders;
use App\Filament\TablePresentation;
use App\Models\Order;
use App\Models\Payment;
use App\Models\Product;
use App\Models\User;
use App\Services\OrderStatusService;
use App\Services\PaymentService;
use Filament\Actions\Action;
use Filament\Actions\ViewAction;
use Filament\Forms\Components\DatePicker;
use Filament\Forms\Components\Repeater;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\Textarea;
use Filament\Forms\Components\TextInput;
use Filament\Infolists\Components\RepeatableEntry;
use Filament\Infolists\Components\TextEntry;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Filters\Filter;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;

class OrderResource extends Resource
{
    protected static ?string $model = Order::class;

    protected static ?string $recordTitleAttribute = 'order_number';

    public static function getGlobalSearchResultUrl(Model $record): ?string
    {
        return static::getUrl('index', ['search' => $record->order_number]);
    }

    protected static string|\BackedEnum|null $navigationIcon = Heroicon::OutlinedShoppingBag;

    protected static ?string $navigationLabel = 'Pesanan';

    protected static string|\UnitEnum|null $navigationGroup = 'Operasional';

    protected static ?int $navigationSort = 20;

    protected static ?string $modelLabel = 'Pesanan';

    protected static ?string $pluralModelLabel = 'Daftar Pesanan';

    public static function getEloquentQuery(): Builder
    {
        return parent::getEloquentQuery()->with(['payments', 'user']);
    }

    public static function form(Schema $schema): Schema
    {
        return $schema->components([
            Select::make('user_id')->label('Pelanggan')->options(fn () => User::query()->orderBy('name')->pluck('name', 'id'))->searchable()->required(),
            DatePicker::make('start_date')->label('Mulai sewa')->native(false)->required()->minDate(today()),
            DatePicker::make('end_date')->label('Selesai sewa')->native(false)->required()->afterOrEqual('start_date'),
            Textarea::make('notes')->label('Catatan')->maxLength(2000),
            Select::make('payment_option')->label('Cara bayar')->options(['full' => 'Bayar penuh', 'deposit_50' => 'DP 50%'])->placeholder('Belum dipilih'),
            Repeater::make('items')->label('Barang sewaan')->schema([
                Select::make('product_id')->label('Produk')->options(fn () => Product::query()->where('is_active', true)->whereHas('category', fn ($query) => $query->where('is_active', true))->pluck('name', 'id'))->searchable()->required()->distinct(),
                TextInput::make('quantity')->label('Jumlah')->integer()->minValue(1)->maxValue(10000)->required(),
            ])->minItems(1)->maxItems(50)->defaultItems(1)->columns(2)->columnSpanFull(),
        ]);
    }

    public static function table(Table $table): Table
    {
        return TablePresentation::configure($table, 'Belum ada pesanan', 'Pesanan yang dibuat akan muncul di sini.')->columns([
            TablePresentation::text('order_number')->label('Nomor')->searchable()->sortable(),
            TablePresentation::text('user.name')->label('Pelanggan')->searchable()->sortable(),
            TablePresentation::text('start_date')->label('Mulai')->formatStateUsing(fn (mixed $state): string => TablePresentation::date($state))->sortable(),
            TablePresentation::text('end_date')->label('Selesai')->formatStateUsing(fn (mixed $state): string => TablePresentation::date($state))->sortable(),
            TablePresentation::text('total_price')->label('Total')->formatStateUsing(fn (mixed $state): string => TablePresentation::rupiah($state))->sortable(),
            TablePresentation::text('payment_state')->label('Pembayaran')->badge()->color(fn (string $state): string => match ($state) {
                'Lunas', 'DP diterima' => 'success',
                'Perlu verifikasi' => 'warning',
                'Batas bayar berakhir' => 'danger',
                default => 'gray',
            })->state(function (Order $record): string {
                if ($record->paidAmount() >= $record->total_price) {
                    return 'Lunas';
                }
                if ($record->payments->contains('status', 'pending')) {
                    return 'Perlu verifikasi';
                }
                if ($record->paymentExpired()) {
                    return 'Batas bayar berakhir';
                }

                return $record->paidAmount() > 0 ? 'DP diterima' : 'Belum dibayar';
            }),
            TablePresentation::text('status')->label('Status')->badge()->color(fn (string $state): string => match ($state) {
                'pending' => 'warning',
                'confirmed' => 'info',
                'ongoing' => 'primary',
                'completed' => 'success',
                'cancelled' => 'danger',
            })->searchable()->sortable()->formatStateUsing(fn (string $state): string => Order::STATUSES[$state]),
        ])->filters([
            SelectFilter::make('status')->options(Order::STATUSES),
            Filter::make('payment_review')->label('Perlu verifikasi pembayaran')
                ->query(fn (Builder $query): Builder => $query->whereHas('payments', fn (Builder $payments): Builder => $payments->where('status', 'pending'))),
            Filter::make('dates')->label('Tanggal mulai sewa')->schema([
                DatePicker::make('from')->label('Dari'), DatePicker::make('until')->label('Sampai'),
            ])->query(fn ($query, array $data) => $query
                ->when($data['from'] ?? null, fn ($query, $date) => $query->whereDate('start_date', '>=', $date))
                ->when($data['until'] ?? null, fn ($query, $date) => $query->whereDate('start_date', '<=', $date))),

            Filter::make('created')->label('Tanggal pesanan dibuat')->schema([
                DatePicker::make('from')->label('Dibuat dari'), DatePicker::make('until')->label('Dibuat sampai'),
            ])->query(fn ($query, array $data) => $query
                ->when($data['from'] ?? null, fn ($query, $date) => $query->whereDate('created_at', '>=', $date))
                ->when($data['until'] ?? null, fn ($query, $date) => $query->whereDate('created_at', '<=', $date))),
            Filter::make('returns')->label('Tanggal pengembalian')->schema([
                DatePicker::make('from')->label('Kembali dari'), DatePicker::make('until')->label('Kembali sampai'),
            ])->query(fn ($query, array $data) => $query
                ->when($data['from'] ?? null, fn ($query, $date) => $query->whereDate('end_date', '>=', $date))
                ->when($data['until'] ?? null, fn ($query, $date) => $query->whereDate('end_date', '<=', $date))),
        ])->recordActions([
            ViewAction::make(),
            TablePresentation::actions([
                Action::make('approvePayment')->label('Terima pembayaran')->color('success')
                    ->schema([static::pendingPaymentField()])
                    ->modalDescription('Cocokkan bukti transfer dengan nominal dan uang yang masuk ke rekening.')
                    ->visible(fn (Order $record): bool => auth()->user()->can('changeStatus', $record)
                        && in_array($record->status, ['pending', 'confirmed'], true)
                        && $record->payments->contains('status', 'pending'))
                    ->action(function (Order $record, array $data): void {
                        $payment = $record->payments()->findOrFail($data['payment_id']);
                        app(PaymentService::class)->review(auth()->user(), $payment, 'approved');
                    }),
                Action::make('rejectPayment')->label('Tolak pembayaran')->color('danger')
                    ->schema([static::pendingPaymentField(), Textarea::make('review_note')->label('Alasan penolakan')->required()->maxLength(2000)])
                    ->visible(fn (Order $record): bool => auth()->user()->can('changeStatus', $record)
                        && in_array($record->status, ['pending', 'confirmed'], true)
                        && $record->payments->contains('status', 'pending'))
                    ->action(function (Order $record, array $data): void {
                        $payment = $record->payments()->findOrFail($data['payment_id']);
                        app(PaymentService::class)->review(auth()->user(), $payment, 'rejected', $data['review_note']);
                    }),
                Action::make('handover')->label('Serahkan alat')->requiresConfirmation()
                    ->visible(fn (Order $record): bool => auth()->user()->can('changeStatus', $record)
                        && in_array('ongoing', OrderStatusService::availableTransitions($record), true))
                    ->action(fn (Order $record) => app(OrderStatusService::class)->change(auth()->user(), $record, 'ongoing')),
                Action::make('returnEquipment')->label('Alat dikembalikan')->color('success')->requiresConfirmation()
                    ->visible(fn (Order $record): bool => auth()->user()->can('changeStatus', $record)
                        && in_array('completed', OrderStatusService::availableTransitions($record), true))
                    ->action(fn (Order $record) => app(OrderStatusService::class)->change(auth()->user(), $record, 'completed')),
                Action::make('cancelOrder')->label('Batalkan pesanan')->color('danger')->requiresConfirmation()
                    ->visible(fn (Order $record): bool => auth()->user()->can('changeStatus', $record)
                        && in_array('cancelled', OrderStatusService::availableTransitions($record), true))
                    ->action(fn (Order $record) => app(OrderStatusService::class)->change(auth()->user(), $record, 'cancelled')),
            ]),
        ])
            ->poll('15s')
            ->defaultSort('id', 'desc')->paginated([10, 25, 50])->defaultPaginationPageOption(10);
    }

    private static function pendingPaymentField(): Select
    {
        return Select::make('payment_id')->label('Bukti pembayaran')
            ->options(fn (Order $record): array => $record->payments->where('status', 'pending')
                ->mapWithKeys(fn (Payment $payment): array => [$payment->id => '#'.$payment->id.' - '.TablePresentation::rupiah($payment->amount).' - '.TablePresentation::date($payment->created_at)])
                ->all())
            ->default(fn (Order $record) => $record->payments->where('status', 'pending')->first()?->id)
            ->in(fn (Order $record): array => $record->payments->where('status', 'pending')->modelKeys())
            ->required();
    }

    public static function getPages(): array
    {
        return ['index' => ManageOrders::route('/')];
    }

    public static function infolist(Schema $schema): Schema
    {
        return $schema->components([
            TextEntry::make('order_number')->label('Nomor pesanan'),
            TextEntry::make('user.name')->label('Pelanggan'),
            TextEntry::make('start_date')->label('Mulai')->formatStateUsing(fn (mixed $state): string => TablePresentation::date($state)),
            TextEntry::make('end_date')->label('Selesai')->formatStateUsing(fn (mixed $state): string => TablePresentation::date($state)),
            TextEntry::make('total_price')->label('Total')->formatStateUsing(fn (mixed $state): string => TablePresentation::rupiah($state)),
            TextEntry::make('status')->label('Status')->badge()
                ->formatStateUsing(fn (string $state): string => Order::STATUSES[$state]),
            TextEntry::make('notes')->label('Catatan')->placeholder(TablePresentation::EMPTY),
            TextEntry::make('payment_option')->label('Cara bayar')->formatStateUsing(fn (string $state): string => match ($state) {
                'full' => 'Bayar penuh', 'deposit_50' => 'DP 50%', default => $state,
            })->placeholder('Belum dipilih'),
            TextEntry::make('paid_amount')->label('Pembayaran diterima')
                ->state(fn (Order $record): string => TablePresentation::rupiah($record->paidAmount())),
            TextEntry::make('remaining_amount')->label('Sisa tagihan')
                ->state(fn (Order $record): string => TablePresentation::rupiah(max(0, $record->total_price - $record->paidAmount()))),
            RepeatableEntry::make('payments')->label('Bukti dan riwayat pembayaran')->schema([
                TextEntry::make('amount')->label('Nominal')->formatStateUsing(fn (mixed $state): string => TablePresentation::rupiah($state)),
                TextEntry::make('status')->label('Pemeriksaan')->badge()->formatStateUsing(fn (string $state): string => match ($state) {
                    'pending' => 'Perlu diperiksa', 'approved' => 'Diterima', 'rejected' => 'Ditolak', default => $state,
                }),
                TextEntry::make('id')->label('Bukti transfer')->formatStateUsing(fn (): string => 'Lihat bukti')
                    ->url(fn (Payment $record): string => route('payment.proof', $record))->openUrlInNewTab(),
                TextEntry::make('review_note')->label('Catatan')->placeholder(TablePresentation::EMPTY),
            ])->columns(2)->columnSpanFull(),
            RepeatableEntry::make('items')->label('Barang')->schema([
                TextEntry::make('product_name')->label('Produk'),
                TextEntry::make('quantity')->label('Jumlah'),
                TextEntry::make('price')->label('Harga/hari')->formatStateUsing(fn (mixed $state): string => TablePresentation::rupiah($state)),
                TextEntry::make('rental_days')->label('Hari'),
                TextEntry::make('subtotal')->label(__('admin.subtotal'))->formatStateUsing(fn (mixed $state): string => TablePresentation::rupiah($state)),
            ])->columns(5)->columnSpanFull(),
        ]);
    }
}

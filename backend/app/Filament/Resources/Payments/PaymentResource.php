<?php

namespace App\Filament\Resources\Payments;

use App\Filament\Resources\Payments\Pages\ManagePayments;
use App\Filament\TablePresentation;
use App\Models\Order;
use App\Models\Payment;
use App\Services\OrderStatusService;
use App\Services\PaymentService;
use Filament\Actions\Action;
use Filament\Forms\Components\Textarea;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Builder;

class PaymentResource extends Resource
{
    protected static ?string $model = Payment::class;

    protected static ?string $navigationLabel = 'Pembayaran';

    protected static ?string $modelLabel = 'Pembayaran';

    protected static ?string $pluralModelLabel = 'Pembayaran';

    protected static string|\UnitEnum|null $navigationGroup = 'Operasional';

    protected static ?int $navigationSort = 30;

    protected static string|\BackedEnum|null $navigationIcon = Heroicon::OutlinedBanknotes;

    public static function canViewAny(): bool
    {
        return auth()->user()?->role === 'admin';
    }

    public static function canCreate(): bool
    {
        return false;
    }

    public static function getEloquentQuery(): Builder
    {
        return parent::getEloquentQuery()->with(['order.user', 'order.payments']);
    }

    public static function form(Schema $schema): Schema
    {
        return $schema->components([]);
    }

    public static function table(Table $table): Table
    {
        return TablePresentation::configure($table, 'Belum ada bukti transfer', 'Bukti transfer dari pelanggan akan muncul di sini.')
            ->columns([
                TablePresentation::text('order.order_number')->label('Pesanan')->searchable()->sortable(),
                TablePresentation::text('order.user.name')->label('Pelanggan')->searchable(),
                TablePresentation::text('order.status')->label('Status pesanan')->badge()
                    ->formatStateUsing(fn (string $state): string => Order::STATUSES[$state])
                    ->color(fn (string $state): string => match ($state) {
                        'pending' => 'warning', 'confirmed' => 'info', 'ongoing' => 'primary',
                        'completed' => 'success', 'cancelled' => 'danger',
                    }),
                TablePresentation::text('amount')->label('Jumlah transfer')->formatStateUsing(fn (mixed $state): string => TablePresentation::rupiah($state))->sortable(),
                TablePresentation::text('payment_state')->label('Pembayaran pesanan')->badge()
                    ->state(fn (Payment $record): string => $record->order->paidAmount() >= $record->order->total_price
                        ? 'Lunas' : ($record->order->paidAmount() > 0 ? 'DP diterima' : 'Belum dibayar'))
                    ->color(fn (string $state): string => $state === 'Lunas' ? 'success' : ($state === 'DP diterima' ? 'warning' : 'gray'))
                    ->description(fn (Payment $record): string => 'Sisa tagihan: '.TablePresentation::rupiah(max(0, $record->order->total_price - $record->order->paidAmount()))),
                TablePresentation::text('status')->label('Pemeriksaan')->formatStateUsing(fn (string $state): string => ['pending' => 'Perlu diperiksa', 'approved' => 'Diterima', 'rejected' => 'Ditolak'][$state])->badge()->color(fn (string $state): string => match ($state) {
                    'pending' => 'warning','approved' => 'success',default => 'danger'
                }),
                TablePresentation::text('is_demo')->label('Mode')->formatStateUsing(fn (bool $state): string => $state ? 'SIMULASI' : 'Transfer nyata'),
                TablePresentation::text('created_at')->label('Dikirim')->formatStateUsing(fn (mixed $state): string => TablePresentation::date($state))->sortable(),
                TablePresentation::text('review_note')->label('Catatan')->wrap(),
            ])->filters([SelectFilter::make('status')->label('Pemeriksaan')->options(['pending' => 'Perlu diperiksa', 'approved' => 'Diterima', 'rejected' => 'Ditolak'])])
            ->recordActions([
                Action::make('proof')->label('Lihat bukti')->url(fn (Payment $record) => route('payment.proof', $record))->openUrlInNewTab(),
                Action::make('approve')->label('Terima pembayaran')->color('success')->requiresConfirmation()
                    ->modalDescription('Cocokkan nominal, rekening tujuan, dan uang masuk. Bukti gambar saja belum membuktikan transfer.')
                    ->visible(fn (Payment $record) => $record->status === 'pending')
                    ->action(fn (Payment $record) => app(PaymentService::class)->review(auth()->user(), $record, 'approved')),
                Action::make('reject')->label('Tolak pembayaran')->color('danger')->schema([Textarea::make('review_note')->label('Alasan penolakan')->required()->maxLength(2000)])
                    ->visible(fn (Payment $record) => $record->status === 'pending')
                    ->action(fn (Payment $record, array $data) => app(PaymentService::class)->review(auth()->user(), $record, 'rejected', $data['review_note'])),
                Action::make('handover')->label('Serahkan alat')->color('primary')->requiresConfirmation()
                    ->modalDescription('Pastikan alat sudah diserahkan kepada pelanggan. Status pesanan akan menjadi Disewa.')
                    ->visible(fn (Payment $record): bool => $record->status === 'approved'
                        && auth()->user()->can('changeStatus', $record->order)
                        && in_array('ongoing', OrderStatusService::availableTransitions($record->order), true))
                    ->action(fn (Payment $record) => app(OrderStatusService::class)->change(auth()->user(), $record->order, 'ongoing')),
                Action::make('returnEquipment')->label('Alat dikembalikan')->color('success')->requiresConfirmation()
                    ->modalDescription('Pastikan semua alat sudah dikembalikan dan diperiksa. Status pesanan akan menjadi Selesai.')
                    ->visible(fn (Payment $record): bool => $record->status === 'approved'
                        && auth()->user()->can('changeStatus', $record->order)
                        && in_array('completed', OrderStatusService::availableTransitions($record->order), true))
                    ->action(fn (Payment $record) => app(OrderStatusService::class)->change(auth()->user(), $record->order, 'completed')),
                Action::make('cancelOrder')->label('Batalkan pesanan')->color('danger')->requiresConfirmation()
                    ->visible(fn (Payment $record): bool => auth()->user()->can('changeStatus', $record->order)
                        && in_array('cancelled', OrderStatusService::availableTransitions($record->order), true))
                    ->action(fn (Payment $record) => app(OrderStatusService::class)->change(auth()->user(), $record->order, 'cancelled')),
            ])->defaultSort('created_at', 'desc')->paginated([10, 25, 50]);
    }

    public static function getPages(): array
    {
        return ['index' => ManagePayments::route('/')];
    }
}

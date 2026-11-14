<?php

namespace App\Filament\Resources\Payments;

use App\Filament\Resources\Payments\Pages\ManagePayments;
use App\Filament\TablePresentation;
use App\Models\Payment;
use App\Services\PaymentService;
use Filament\Actions\Action;
use Filament\Forms\Components\Textarea;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;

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
                TablePresentation::text('amount')->label('Jumlah transfer')->formatStateUsing(fn (mixed $state): string => TablePresentation::rupiah($state))->sortable(),
                TablePresentation::text('status')->label('Pemeriksaan')->formatStateUsing(fn (string $state): string => ['pending' => 'Perlu diperiksa', 'approved' => 'Diterima', 'rejected' => 'Ditolak'][$state])->badge()->color(fn (string $state): string => match ($state) {
                    'pending' => 'warning','approved' => 'success',default => 'danger'
                }),
                TablePresentation::text('is_demo')->label('Mode')->formatStateUsing(fn (bool $state): string => $state ? 'SIMULASI' : 'Transfer nyata'),
                TablePresentation::text('created_at')->label('Dikirim')->formatStateUsing(fn (mixed $state): string => TablePresentation::date($state))->sortable(),
                TablePresentation::text('review_note')->label('Catatan')->wrap(),
            ])->filters([SelectFilter::make('status')->label('Pemeriksaan')->options(['pending' => 'Perlu diperiksa', 'approved' => 'Diterima', 'rejected' => 'Ditolak'])])
            ->recordActions([
                Action::make('proof')->label('Lihat')->url(fn (Payment $record) => route('payment.proof', $record))->openUrlInNewTab(),
                TablePresentation::actions([Action::make('approve')->label('Terima')->color('success')->requiresConfirmation()
                    ->modalDescription('Cocokkan nominal, rekening tujuan, dan uang masuk. Bukti gambar saja belum membuktikan transfer.')
                    ->visible(fn (Payment $record) => $record->status === 'pending')
                    ->action(fn (Payment $record) => app(PaymentService::class)->review(auth()->user(), $record, 'approved')),
                    Action::make('reject')->label('Tolak')->color('danger')->schema([Textarea::make('review_note')->label('Alasan penolakan')->required()->maxLength(2000)])
                        ->visible(fn (Payment $record) => $record->status === 'pending')
                        ->action(fn (Payment $record, array $data) => app(PaymentService::class)->review(auth()->user(), $record, 'rejected', $data['review_note'])),
                ]),
            ])->defaultSort('created_at', 'desc')->paginated([10, 25, 50]);
    }

    public static function getPages(): array
    {
        return ['index' => ManagePayments::route('/')];
    }
}

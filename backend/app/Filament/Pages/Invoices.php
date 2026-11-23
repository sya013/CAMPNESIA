<?php

namespace App\Filament\Pages;

use App\Filament\TablePresentation;
use App\Models\OrderItem;
use Filament\Infolists\Components\RepeatableEntry;
use Filament\Infolists\Components\RepeatableEntry\TableColumn;
use Filament\Infolists\Components\TextEntry;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Illuminate\Support\Collection;

class Invoices extends WorkspaceTablePage
{
    protected static ?string $navigationLabel = 'Invoice';

    protected static ?string $title = 'Invoice';

    protected static string|\UnitEnum|null $navigationGroup = 'Operasional';

    protected static ?int $navigationSort = 40;

    protected static string|\BackedEnum|null $navigationIcon = Heroicon::OutlinedDocumentText;

    public const MODULE = 'invoices';

    public function invoiceDetails(Schema $schema): Schema
    {
        return $schema->components([
            RepeatableEntry::make('items')->label('Barang sewaan')->placeholder('Belum ada barang pada pesanan ini.')
                ->state(fn (): Collection => $this->invoice?->items ?? collect())
                ->table([
                    TableColumn::make('Alat'), TableColumn::make('Jumlah'), TableColumn::make('Hari'),
                    TableColumn::make('Tarif/hari'), TableColumn::make('Subtotal'),
                ])->schema([
                    TextEntry::make('product_name')->label('Alat')->state(fn (OrderItem $record): ?string => $record->product_name ?? $record->product?->name)->placeholder(TablePresentation::EMPTY),
                    TextEntry::make('quantity')->label('Jumlah'),
                    TextEntry::make('rental_days')->label('Hari')->state(fn (OrderItem $record): int => $record->rental_days ?? ((int) $this->invoice->start_date->diffInDays($this->invoice->end_date) + 1)),
                    TextEntry::make('price')->label('Tarif/hari')->formatStateUsing(fn (mixed $state): string => TablePresentation::rupiah($state)),
                    TextEntry::make('subtotal')->label(__('admin.subtotal'))->formatStateUsing(fn (mixed $state): string => TablePresentation::rupiah($state)),
                ]),
        ]);
    }
}

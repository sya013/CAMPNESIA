<?php

namespace App\Filament\Pages;

use Filament\Forms\Components\DatePicker;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;

class ProductStock extends WorkspaceTablePage
{
    protected static ?string $navigationLabel = 'Stok Produk';

    protected static ?string $title = 'Stok Produk';

    protected static string|\UnitEnum|null $navigationGroup = 'Katalog';

    protected static ?int $navigationSort = 20;

    protected static string|\BackedEnum|null $navigationIcon = Heroicon::OutlinedArchiveBox;

    public const MODULE = 'stock';

    public function rentalDates(Schema $schema): Schema
    {
        return $schema->components([
            DatePicker::make('startDate')->label('Mulai sewa')->native(false)->displayFormat('j M Y')->format('Y-m-d')->minDate('2000-01-01')->maxDate('2099-12-31')->required(),
            DatePicker::make('endDate')->label('Selesai sewa')->native(false)->displayFormat('j M Y')->format('Y-m-d')->minDate('2000-01-01')->maxDate('2099-12-31')->required(),
        ])->columns(2);
    }
}

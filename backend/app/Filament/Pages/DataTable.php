<?php

namespace App\Filament\Pages;

class DataTable extends WorkspacePage
{
    protected static bool $shouldRegisterNavigation = false;

    public const MODULE = 'table';

    protected static ?string $navigationLabel = 'Tabel';

    protected static ?string $title = 'Tabel';

    protected static string|\UnitEnum|null $navigationGroup = 'Halaman';

    protected static ?int $navigationSort = 130;
}

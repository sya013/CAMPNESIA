<?php

namespace App\Filament\Pages;

class Contacts extends WorkspacePage
{
    protected static bool $shouldRegisterNavigation = false;

    public const MODULE = 'contacts';

    protected static ?string $navigationLabel = 'Kontak';

    protected static ?string $title = 'Kontak';

    protected static string|\UnitEnum|null $navigationGroup = 'Halaman';

    protected static ?int $navigationSort = 90;
}

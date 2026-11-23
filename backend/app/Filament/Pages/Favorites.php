<?php

namespace App\Filament\Pages;

use Filament\Support\Icons\Heroicon;

class Favorites extends WorkspaceTablePage
{
    protected static ?string $navigationLabel = 'Favorit';

    protected static ?string $title = 'Favorit';

    protected static string|\UnitEnum|null $navigationGroup = 'Katalog';

    protected static ?int $navigationSort = 30;

    protected static string|\BackedEnum|null $navigationIcon = Heroicon::OutlinedStar;

    public const MODULE = 'favorites';
}

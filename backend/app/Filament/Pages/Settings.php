<?php

namespace App\Filament\Pages;

class Settings extends WorkspacePage
{
    protected static bool $shouldRegisterNavigation = false;

    public const MODULE = 'settings';

    protected static ?string $navigationLabel = 'Identitas Usaha';

    protected static ?string $title = 'Identitas Usaha';

    protected static string|\UnitEnum|null $navigationGroup = 'Lainnya';

    protected static ?int $navigationSort = 140;

    public static function canAccess(): bool
    {
        return parent::canAccess() && auth()->user()?->role === 'admin';
    }
}

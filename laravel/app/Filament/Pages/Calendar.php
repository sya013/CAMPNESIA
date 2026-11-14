<?php

namespace App\Filament\Pages;

class Calendar extends WorkspacePage
{
    protected static bool $shouldRegisterNavigation = false;

    public const MODULE = 'calendar';

    protected static ?string $navigationLabel = 'Kalender';

    protected static ?string $title = 'Kalender';

    protected static string|\UnitEnum|null $navigationGroup = 'Halaman';

    protected static ?int $navigationSort = 70;
}

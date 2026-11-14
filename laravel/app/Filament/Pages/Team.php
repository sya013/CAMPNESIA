<?php

namespace App\Filament\Pages;

class Team extends WorkspacePage
{
    protected static bool $shouldRegisterNavigation = false;

    public const MODULE = 'team';

    protected static ?string $navigationLabel = 'Tim';

    protected static ?string $title = 'Tim';

    protected static string|\UnitEnum|null $navigationGroup = 'Halaman';

    protected static ?int $navigationSort = 120;
}

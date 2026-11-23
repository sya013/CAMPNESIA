<?php

namespace App\Filament\Pages;

class Pricing extends WorkspacePage
{
    protected static bool $shouldRegisterNavigation = false;

    public const MODULE = 'pricing';

    protected static ?string $navigationLabel = 'Tarif Sewa';

    protected static ?string $title = 'Tarif Sewa';

    protected static string|\UnitEnum|null $navigationGroup = 'Halaman';

    protected static ?int $navigationSort = 60;
}

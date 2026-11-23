<?php

namespace App\Filament\Pages;

class UiElements extends WorkspacePage
{
    protected static bool $shouldRegisterNavigation = false;

    public const MODULE = 'ui-elements';

    protected static ?string $navigationLabel = 'Komponen UI';

    protected static ?string $title = 'Komponen UI';

    protected static string|\UnitEnum|null $navigationGroup = 'Halaman';

    protected static ?int $navigationSort = 110;
}

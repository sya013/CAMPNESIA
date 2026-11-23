<?php

namespace App\Filament\Pages;

class Todo extends WorkspacePage
{
    protected static bool $shouldRegisterNavigation = false;

    public const MODULE = 'todo';

    protected static ?string $navigationLabel = 'Tugas';

    protected static ?string $title = 'Tugas';

    protected static string|\UnitEnum|null $navigationGroup = 'Halaman';

    protected static ?int $navigationSort = 80;
}

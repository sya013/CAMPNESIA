<?php

namespace App\Filament\Pages;

use Filament\Actions\Action;
use Filament\Support\Icons\Heroicon;

class Inbox extends WorkspaceTablePage
{
    protected static ?string $navigationLabel = 'Kotak Masuk';

    protected static ?string $title = 'Kotak Masuk';

    protected static string|\UnitEnum|null $navigationGroup = 'Operasional';

    protected static ?int $navigationSort = 50;

    protected static string|\BackedEnum|null $navigationIcon = Heroicon::OutlinedInbox;

    public const MODULE = 'inbox';

    protected function getHeaderActions(): array
    {
        return [Action::make('compose')->label('Tulis pesan')->action(fn () => $this->openForm())];
    }
}

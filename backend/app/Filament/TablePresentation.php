<?php

namespace App\Filament;

use Carbon\Carbon;
use DateTimeInterface;
use Filament\Actions\Action;
use Filament\Actions\ActionGroup;
use Filament\Actions\DeleteAction;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;

class TablePresentation
{
    public const LOW_STOCK_THRESHOLD = 5;

    public const EMPTY = '–';

    public static function text(string $name): TextColumn
    {
        return TextColumn::make($name)->placeholder(self::EMPTY);
    }

    public static function date(string|DateTimeInterface|null $value): string
    {
        return blank($value) ? self::EMPTY : Carbon::parse($value)->locale('id')->translatedFormat('j M Y');
    }

    public static function rupiah(int|float|string|null $value): string
    {
        return blank($value) ? self::EMPTY : 'Rp'.number_format((float) $value, 0, ',', '.');
    }

    public static function dateRange(string $start, string $end): string
    {
        $from = Carbon::parse($start);
        $to = Carbon::parse($end);
        if ($from->isSameDay($to)) {
            return self::date($start);
        }
        if ($from->format('Y-m') === $to->format('Y-m')) {
            return $from->format('j').'–'.self::date($end);
        }

        return self::date($start).'–'.self::date($end);
    }

    public static function active(): TextColumn
    {
        return self::text('is_active')->label('Aktif')->badge()
            ->formatStateUsing(fn (bool $state): string => $state ? 'Aktif' : 'Nonaktif')
            ->color(fn (bool $state): string => $state ? 'success' : 'gray')->sortable();
    }

    public static function configure(Table $table, string $heading, string $description): Table
    {
        return $table->extraAttributes(['class' => 'cn-resource-table'])
            ->emptyStateIcon(Heroicon::OutlinedInbox)
            ->emptyStateHeading($heading)->emptyStateDescription($description)
            ->recordActionsColumnLabel('Aksi');
    }

    /** @param array<Action> $actions */
    public static function actions(array $actions): ActionGroup
    {
        return ActionGroup::make($actions)->label('Aksi lainnya')
            ->icon(Heroicon::EllipsisHorizontal)->iconButton()
            ->extraAttributes(['aria-label' => 'Aksi lainnya']);
    }

    public static function delete(string $reason): DeleteAction
    {
        return DeleteAction::make()->requiresConfirmation()
            ->modalHeading(fn (DeleteAction $action): string => 'Hapus '.$action->getRecordTitle().'?')
            ->modalDescription('Data yang dihapus tidak dapat dipulihkan. Lanjutkan menghapus?')
            ->modalSubmitActionLabel('Ya, hapus')->modalCancelActionLabel('Batal')
            ->authorizationTooltip()->authorizationMessage($reason);
    }
}

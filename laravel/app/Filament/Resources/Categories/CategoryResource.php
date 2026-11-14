<?php

namespace App\Filament\Resources\Categories;

use App\Filament\Resources\Categories\Pages\ManageCategories;
use App\Filament\Resources\Products\ProductResource;
use App\Filament\TablePresentation;
use App\Models\Category;
use Filament\Actions\EditAction;
use Filament\Forms\Components\Textarea;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Toggle;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Filters\TernaryFilter;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Model;

class CategoryResource extends Resource
{
    protected static ?string $model = Category::class;

    protected static ?string $recordTitleAttribute = 'name';

    public static function getGlobalSearchResultUrl(Model $record): ?string
    {
        return static::getUrl('index', ['search' => $record->name]);
    }

    protected static string|\BackedEnum|null $navigationIcon = Heroicon::OutlinedSquares2x2;

    protected static ?string $navigationLabel = 'Kategori';

    protected static string|\UnitEnum|null $navigationGroup = 'Katalog';

    protected static ?int $navigationSort = 40;

    protected static ?string $modelLabel = 'Kategori';

    protected static ?string $pluralModelLabel = 'Kategori';

    public static function form(Schema $schema): Schema
    {
        return $schema->components([
            TextInput::make('name')->label('Nama')->required()->maxLength(255),
            TextInput::make('slug')->label(__('admin.slug'))->required()->regex('/^[a-z0-9]+(?:-[a-z0-9]+)*$/')->maxLength(255)->unique(ignoreRecord: true),
            Textarea::make('description')->label('Deskripsi')->maxLength(10000),
            Toggle::make('is_active')->label('Aktif')->default(true),
        ]);
    }

    public static function table(Table $table): Table
    {
        return TablePresentation::configure($table, 'Belum ada kategori', 'Kategori yang ditambahkan akan muncul di sini.')->columns([
            TablePresentation::text('name')->label('Nama')->searchable()->sortable(),
            TablePresentation::text('slug')->label(__('admin.slug'))->searchable()->sortable(),
            TablePresentation::text('products_count')->label('Produk')->counts('products')->sortable()
                ->color('primary')->url(fn (Category $record): string => ProductResource::getUrl('index', ['filters' => ['category_id' => ['value' => $record->id]]]))
                ->extraAttributes(fn (Category $record): array => ['aria-label' => 'Lihat produk kategori '.$record->name]),
            TablePresentation::active(),
        ])->filters([TernaryFilter::make('is_active')->label('Aktif')])->recordActions([EditAction::make(), TablePresentation::actions([
            TablePresentation::delete('Hanya admin yang dapat menghapus kategori yang belum memiliki produk.'),
        ])])
            ->defaultSort('id', 'desc')->paginated([10, 25, 50])->defaultPaginationPageOption(10);
    }

    public static function getPages(): array
    {
        return ['index' => ManageCategories::route('/')];
    }
}

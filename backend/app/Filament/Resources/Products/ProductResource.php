<?php

namespace App\Filament\Resources\Products;

use App\Filament\Resources\Products\Pages\ManageProducts;
use App\Filament\TablePresentation;
use App\Models\Favorite;
use App\Models\Product;
use App\Services\StockAvailability;
use Filament\Actions\Action;
use Filament\Actions\EditAction;
use Filament\Forms\Components\FileUpload;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\Textarea;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Toggle;
use Filament\Resources\Pages\ManageRecords;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\ImageColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Filters\TernaryFilter;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class ProductResource extends Resource
{
    protected static ?string $model = Product::class;

    protected static ?string $recordTitleAttribute = 'name';

    public static function getGlobalSearchResultUrl(Model $record): ?string
    {
        return static::getUrl('index', ['search' => $record->name]);
    }

    protected static string|\BackedEnum|null $navigationIcon = Heroicon::OutlinedCube;

    protected static ?string $navigationLabel = 'Produk';

    protected static string|\UnitEnum|null $navigationGroup = 'Katalog';

    protected static ?int $navigationSort = 10;

    protected static ?string $modelLabel = 'Produk';

    protected static ?string $pluralModelLabel = 'Produk';

    public static function form(Schema $schema): Schema
    {
        return $schema->components([
            Select::make('category_id')->label('Kategori')->relationship('category', 'name')->searchable()->preload()->required(),
            TextInput::make('name')->label('Nama')->required()->maxLength(255),
            TextInput::make('slug')->label(__('admin.slug'))->required()->regex('/^[a-z0-9]+(?:-[a-z0-9]+)*$/')->maxLength(255)->unique(ignoreRecord: true),
            Textarea::make('description')->label('Deskripsi')->maxLength(10000),
            Select::make('recommended_for')->label('Rekomendasi tujuan')->multiple()
                ->options(Product::RECOMMENDATION_DESTINATIONS)->in(array_keys(Product::RECOMMENDATION_DESTINATIONS))->default([])
                ->helperText('Produk akan muncul di rekomendasi aplikasi sesuai tujuan yang dipilih. Boleh pilih lebih dari satu.'),
            TextInput::make('price_per_day')->label('Harga per hari')->prefix('Rp')->integer()->minValue(0)->maxValue(1000000000)->required(),
            TextInput::make('stock')->label('Stok')->integer()->minValue(0)->maxValue(1000000)->required(),
            FileUpload::make('image')->label('Gambar')->image()->acceptedFileTypes(['image/jpeg', 'image/png', 'image/webp'])->maxSize(4096)->disk('public')->directory('products')->visibility('public'),
            Toggle::make('is_active')->label('Aktif')->default(true),
        ]);
    }

    public static function table(Table $table): Table
    {
        return TablePresentation::configure($table, 'Belum ada produk', 'Produk yang ditambahkan akan muncul di sini.')->columns([
            ImageColumn::make('image')->label('Gambar')->disk('public')->imageWidth(48)->imageHeight(48)->square()
                ->placeholder(TablePresentation::EMPTY)->alt(fn (Product $record): string => $record->name)
                ->extraImgAttributes(['style' => 'object-fit: cover', 'width' => 48, 'height' => 48]),
            TablePresentation::text('name')->label('Nama')->searchable()->sortable(),
            TablePresentation::text('category.name')->label('Kategori')->searchable()->sortable(),
            TablePresentation::text('recommended_for')->label('Rekomendasi')->badge()
                ->formatStateUsing(fn (string $state): string => Product::RECOMMENDATION_DESTINATIONS[$state] ?? $state),
            TablePresentation::text('price_per_day')->label('Harga/hari')->formatStateUsing(fn (mixed $state): string => TablePresentation::rupiah($state))->sortable(),
            TablePresentation::text('stock')->label('Stok')->sortable()->badge()
                ->color(fn (int $state): string => $state <= TablePresentation::LOW_STOCK_THRESHOLD ? 'warning' : 'gray')
                ->formatStateUsing(fn (int $state): string => $state <= TablePresentation::LOW_STOCK_THRESHOLD ? $state.' · Stok rendah' : (string) $state),
            TablePresentation::active(),
        ])->filters([SelectFilter::make('category_id')->label('Kategori')->relationship('category', 'name'), TernaryFilter::make('is_active')->label('Aktif')])->recordActions([
            EditAction::make()->using(function (Product $record, array $data, ManageRecords $livewire): Product {
                return DB::transaction(function () use ($record, $data, $livewire): Product {
                    $product = Product::query()->lockForUpdate()->findOrFail($record->id);
                    $peak = app(StockAvailability::class)->reserved($product->id, today()->toDateString(), '9999-12-30');
                    if ($data['stock'] < $peak) {
                        $path = $livewire->getSchema($livewire->getMountedActionSchemaName())->getStatePath();
                        throw ValidationException::withMessages([$path.'.stock' => 'Stok lebih kecil daripada jumlah yang sudah dipesan.']);
                    }
                    $product->update($data);

                    return $product;
                }, attempts: 3);
            }),
            Action::make('favorite')->label(fn (Product $record): string => Favorite::query()->where('user_id', auth()->id())->where('product_id', $record->id)->exists() ? 'Hapus favorit' : 'Favoritkan')
                ->iconButton()->icon(fn (Product $record): Heroicon => Favorite::query()->where('user_id', auth()->id())->where('product_id', $record->id)->exists() ? Heroicon::Star : Heroicon::OutlinedStar)
                ->color('primary')->extraAttributes(fn (Product $record): array => [
                    'aria-label' => 'Favorit: '.$record->name,
                    'aria-pressed' => Favorite::query()->where('user_id', auth()->id())->where('product_id', $record->id)->exists() ? 'true' : 'false',
                ])
                ->action(function (Product $record): void {
                    $favorite = Favorite::query()->where('user_id', auth()->id())->where('product_id', $record->id)->first();
                    if ($favorite) {
                        $favorite->delete();
                    } else {
                        Favorite::query()->firstOrCreate(['user_id' => auth()->id(), 'product_id' => $record->id]);
                    }
                }),
            TablePresentation::actions([
                TablePresentation::delete('Hanya admin yang dapat menghapus produk yang belum pernah masuk pesanan.'),
            ]),
        ])
            ->defaultSort('id', 'desc')->paginated([10, 25, 50])->defaultPaginationPageOption(10);
    }

    public static function getPages(): array
    {
        return ['index' => ManageProducts::route('/')];
    }
}

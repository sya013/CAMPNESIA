<?php

namespace App\Filament\Resources\Users;

use App\Filament\Resources\Users\Pages\ManageUsers;
use App\Filament\TablePresentation;
use App\Models\User;
use Filament\Actions\EditAction;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\Textarea;
use Filament\Forms\Components\TextInput;
use Filament\Resources\Pages\ManageRecords;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\Gate;
use Illuminate\Validation\ValidationException;

class UserResource extends Resource
{
    protected static ?string $model = User::class;

    protected static ?string $recordTitleAttribute = 'name';

    public static function getGlobalSearchResultUrl(Model $record): ?string
    {
        return static::getUrl('index', ['search' => $record->name]);
    }

    protected static string|\BackedEnum|null $navigationIcon = Heroicon::OutlinedUsers;

    protected static ?string $navigationLabel = 'Pengguna';

    protected static string|\UnitEnum|null $navigationGroup = 'Pengaturan';

    protected static ?int $navigationSort = 20;

    protected static ?string $modelLabel = 'Pengguna';

    protected static ?string $pluralModelLabel = 'Pengguna';

    public static function form(Schema $schema): Schema
    {
        return $schema->components([
            TextInput::make('name')->label('Nama')->required()->maxLength(255),
            TextInput::make('email')->label(__('admin.email'))->email()->required()->maxLength(255)->unique(ignoreRecord: true),
            TextInput::make('password')->label('Kata sandi')->password()->minLength(8)->maxLength(128)->required(fn (string $operation): bool => $operation === 'create')->dehydrated(fn (?string $state): bool => filled($state)),
            TextInput::make('phone')->label('Telepon')->maxLength(30),
            Textarea::make('address')->label('Alamat')->maxLength(2000),
            Select::make('role')->label(__('admin.role'))->options(__('admin.roles'))->in(['admin', 'customer'])->default('customer')->required(),
        ]);
    }

    public static function table(Table $table): Table
    {
        return TablePresentation::configure($table, 'Belum ada pengguna', 'Pengguna yang terdaftar akan muncul di sini.')->columns([
            TablePresentation::text('name')->label('Nama')->searchable()->sortable(),
            TablePresentation::text('email')->label(__('admin.email'))->searchable()->sortable(),
            TablePresentation::text('phone')->label('Telepon')->searchable(),
            TablePresentation::text('role')->label(__('admin.role'))->formatStateUsing(fn (string $state): string => __('admin.roles.'.$state))->badge()
                ->color(fn (string $state): string => $state === 'admin' ? 'primary' : 'gray')->searchable()->sortable(),
            TablePresentation::text('created_at')->label('Dibuat')->formatStateUsing(fn (mixed $state): string => TablePresentation::date($state))->sortable(),
        ])->filters([SelectFilter::make('role')->label(__('admin.role'))->options(__('admin.roles'))])->recordActions([
            EditAction::make()->using(function (User $record, array $data, ManageRecords $livewire): User {
                Gate::authorize('update', $record);
                if ($record->id === auth()->id() && $data['role'] !== 'admin') {
                    $path = $livewire->getSchema($livewire->getMountedActionSchemaName())->getStatePath();
                    throw ValidationException::withMessages([$path.'.role' => 'Anda tidak dapat menurunkan peran akun sendiri.']);
                }
                $role = $data['role'];
                unset($data['role']);
                $record->fill($data);
                $record->role = $role;
                $record->save();

                return $record;
            }),
        ])
            ->defaultSort('id', 'desc')->paginated([10, 25, 50])->defaultPaginationPageOption(10);
    }

    public static function getPages(): array
    {
        return ['index' => ManageUsers::route('/')];
    }

    public static function createUser(array $data): User
    {
        Gate::authorize('create', User::class);
        $role = $data['role'];
        unset($data['role']);
        $user = new User($data);
        $user->role = $role;
        $user->save();

        return $user;
    }
}

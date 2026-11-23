<?php

namespace App\Filament\Pages;

use App\Models\BusinessSetting;
use Filament\Pages\Page;
use Filament\Support\Icons\Heroicon;
use Illuminate\Database\QueryException;
use Livewire\Attributes\Locked;
use Throwable;

class PaymentSettings extends Page
{
    protected static ?string $navigationLabel = 'Rekening';

    protected static ?string $title = 'Rekening';

    protected static string|\UnitEnum|null $navigationGroup = 'Pengaturan';

    protected static ?int $navigationSort = 10;

    protected static string|\BackedEnum|null $navigationIcon = Heroicon::OutlinedBuildingLibrary;

    protected string $view = 'filament.pages.payment-settings';

    public string $bankName = 'BCA';

    public string $accountNumber = '0001234567';

    public string $accountHolder = 'CAMPNESIA RENTAL';

    public bool $demo = true;

    public bool $saved = false;

    #[Locked]
    public bool $loadError = false;

    #[Locked]
    public bool $hasSettings = true;

    public static function canAccess(): bool
    {
        return auth()->user()?->role === 'admin';
    }

    public function mount(): void
    {
        abort_unless(static::canAccess(), 403);
        $this->loadError = false;
        try {
            $s = BusinessSetting::query()->find(1);
        } catch (QueryException $exception) {
            report($exception);
            $this->loadError = true;

            return;
        }
        $this->hasSettings = $s !== null;
        $this->bankName = $s?->bank_name ?? 'BCA';
        $this->accountNumber = $s?->bank_account ?? '0001234567';
        $this->accountHolder = $s?->bank_holder ?? 'CAMPNESIA RENTAL';
        $this->demo = $s?->payment_demo ?? true;
    }

    public function exception(Throwable $e, \Closure $stopPropagation): void
    {
        if ($e instanceof QueryException) {
            report($e);
            $this->addError('data', 'Rekening belum dapat disimpan. Periksa koneksi database, lalu coba lagi.');
            $stopPropagation();
        }
    }

    public function retryLoad(): void
    {
        $this->mount();
    }

    public function save(): void
    {
        abort_unless(static::canAccess(), 403);
        $this->saved = false;
        $this->validate(['bankName' => 'required|string|max:100', 'accountNumber' => 'required|regex:/^[0-9]{6,30}$/', 'accountHolder' => 'required|string|max:150', 'demo' => 'boolean']);
        if (! $this->demo && $this->accountNumber === '0001234567') {
            $this->addError('accountNumber', 'Ganti nomor contoh dengan rekening asli yang telah diperiksa.');

            return;
        }
        BusinessSetting::query()->updateOrCreate(['id' => 1], ['name' => BusinessSetting::query()->find(1)?->name ?? 'CAMPNESIA',
            'bank_name' => $this->bankName, 'bank_account' => $this->accountNumber, 'bank_holder' => $this->accountHolder, 'payment_demo' => $this->demo]);
        $this->saved = true;
    }
}

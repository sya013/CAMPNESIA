<x-filament-panels::page>
    <div class="cw-page cw-payment-settings">
        <p class="cw-feedback" wire:loading.delay role="status">Memproses rekening, tunggu sebentar.</p>
        <p class="cw-error" wire:offline role="alert">Koneksi terputus. Sambungkan kembali, lalu ulangi tindakan.</p>
        @if ($loadError)
            <div class="cw-error" role="alert"><p>Rekening belum dapat dimuat. Periksa koneksi database, lalu coba lagi.</p><x-filament::button wire:click="retryLoad" type="button">Coba lagi</x-filament::button></div>
        @else
    <form wire:submit="save" class="cw-payment-form">
        @if ($saved)<p class="cw-feedback" role="status">Rekening pembayaran disimpan</p>@endif
        @error('data')<p class="cw-error" role="alert">{{ $message }}</p>@enderror
        @if (! $hasSettings && ! $saved)<p class="cw-feedback">Belum ada rekening tersimpan. Periksa isian sebelum menyimpan.</p>@endif
        @if ($demo)<div class="cw-simulation-alert" role="alert"><x-heroicon-o-exclamation-triangle aria-hidden="true"/><p>Mode simulasi. Jangan transfer uang ke nomor contoh.</p></div>@endif
        <label>Bank <x-filament::input.wrapper><x-filament::input wire:model="bankName" /></x-filament::input.wrapper></label>
        @error('bankName') <p role="alert">{{ $message }}</p> @enderror
        <label>Nomor rekening <x-filament::input.wrapper><x-filament::input wire:model="accountNumber" inputmode="numeric" /></x-filament::input.wrapper></label>
        @error('accountNumber') <p role="alert">{{ $message }}</p> @enderror
        <label>Atas nama <x-filament::input.wrapper><x-filament::input wire:model="accountHolder" /></x-filament::input.wrapper></label>
        @error('accountHolder') <p role="alert">{{ $message }}</p> @enderror
        <label style="display:flex;gap:.75rem;align-items:center;min-height:44px"><input type="checkbox" wire:model="demo"> Simulasi, tanpa transfer uang sungguhan</label>
        <x-filament::button class="cw-save-account" type="submit" wire:loading.attr="disabled">Simpan rekening</x-filament::button>
    </form>
        @endif
    </div>
</x-filament-panels::page>

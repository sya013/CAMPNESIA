<?php

namespace Database\Seeders;

use App\Models\BusinessSetting;
use Illuminate\Database\Seeder;

class PickupLocationSeeder extends Seeder
{
    public function run(): void
    {
        $settings = BusinessSetting::query()->find(1);
        if ($settings === null) {
            $settings = new BusinessSetting;
            $settings->id = 1;
            $settings->name = 'Campnesia';
        }

        $settings->fill([
            'pickup_address' => 'Jl. Kaliurang KM 5, Depok, Sleman, DI Yogyakarta',
            'operating_hours' => 'Senin–Minggu, 08.00–20.00 WIB',
            'pickup_notes' => 'Alamat contoh untuk demo. Ambil alat sesuai tanggal pesanan setelah pembayaran lunas dan diverifikasi admin.',
        ]);
        $settings->save();

        $this->command?->info('Lokasi pengambilan Campnesia berhasil disimpan.');
    }
}

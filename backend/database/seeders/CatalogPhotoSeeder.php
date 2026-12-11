<?php

namespace Database\Seeders;

use App\Models\Product;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use RuntimeException;

class CatalogPhotoSeeder extends Seeder
{
    public function run(): void
    {
        $photos = [
            'baselayer' => 'products/alat-pendukung/baselayer.jpg',
            'capitan' => 'products/aksesoris/capitan.jpg',
        ];

        foreach ($photos as $path) {
            if (! Storage::disk('public')->exists($path)) {
                throw new RuntimeException('File foto belum tersedia: '.$path);
            }
        }

        DB::transaction(function () use ($photos): void {
            $this->call(TendaCatalogSeeder::class);

            foreach ($photos as $slug => $path) {
                $product = Product::query()->where('slug', $slug)->lockForUpdate()->firstOrFail();

                if ($product->image === $path) {
                    $this->command?->info($product->name.': alamat foto di database sudah benar ('.$path.').');

                    continue;
                }

                $product->image = $path;
                $product->save();
                $this->command?->info($product->name.': alamat foto diperbaiki menjadi '.$path.'.');
            }
        });

        $this->command?->info('Selesai. Pemetaan foto katalog disimpan. Muat ulang aplikasi untuk mengambil data terbaru.');
    }
}

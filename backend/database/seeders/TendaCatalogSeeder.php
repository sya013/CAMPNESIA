<?php

namespace Database\Seeders;

use App\Models\Category;
use App\Models\Product;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use RuntimeException;

class TendaCatalogSeeder extends Seeder
{
    public function run(): void
    {
        $catalog = [
            [
                'name' => 'Tenda Kap. 2 Eiger Flash',
                'image' => 'products/tenda/eiger flash.png',
                'price_per_day' => 30000,
                'description' => 'Tenda Eiger Flash berkapasitas 2 orang untuk tempat beristirahat saat camping. Sesuaikan jumlah pengguna dan barang bawaan agar ruang di dalam tenda tetap nyaman.',
            ],
            [
                'name' => 'Tenda Kap. 2 Eiger X - Hornbill',
                'image' => 'products/tenda/X HORNBIL.png',
                'price_per_day' => 25000,
                'description' => 'Tenda Eiger X - Hornbill berkapasitas 2 orang untuk kegiatan camping berdua. Pilih area pemasangan yang rata dan periksa kelengkapan tenda saat pengambilan.',
            ],
            [
                'name' => 'Tenda Kap. 2 LWY Compass Alloy',
                'image' => 'products/tenda/LWY 2 p.jpg',
                'price_per_day' => 25000,
                'description' => 'Tenda LWY Compass Alloy berkapasitas 2 orang untuk melengkapi perlengkapan camping. Atur barang bawaan sesuai ruang yang tersedia dan periksa pemasangan sebelum digunakan.',
            ],
            [
                'name' => 'Tenda Kap. 2 Naturehike',
                'image' => 'products/tenda/naturhike 2 person.jpg',
                'price_per_day' => 27000,
                'description' => 'Tenda Naturehike berkapasitas 2 orang untuk tempat beristirahat selama berkemah. Sesuaikan pilihan lokasi dan perlengkapan tidur dengan kondisi cuaca di tujuan.',
            ],
            [
                'name' => 'Tenda Kap. 3 Eiger Shipton',
                'image' => 'products/tenda/SHIPTON 3P.png',
                'price_per_day' => 35000,
                'description' => 'Tenda Eiger Shipton berkapasitas 3 orang untuk camping bersama teman atau keluarga. Pertimbangkan ruang barang bawaan saat menentukan jumlah pengguna.',
            ],
            [
                'name' => 'Tenda Kap. 4/5 Borneo',
                'image' => 'products/tenda/borneo.jpg',
                'price_per_day' => 32000,
                'description' => 'Tenda Borneo dengan kapasitas tercantum 4–5 orang untuk camping bersama rombongan. Sesuaikan jumlah pengguna dengan ruang perlengkapan dan kebutuhan kenyamanan.',
            ],
            [
                'name' => 'Tenda Kap. 4/5 LWY Compass Alloy',
                'image' => 'products/tenda/lwy 4 p.png',
                'price_per_day' => 30000,
                'description' => 'Tenda LWY Compass Alloy dengan kapasitas tercantum 4–5 orang untuk berkemah bersama teman atau keluarga. Atur perlengkapan agar ruang istirahat tetap nyaman.',
            ],
        ];

        foreach ($catalog as $item) {
            if (isset($item['image']) && ! Storage::disk('public')->exists($item['image'])) {
                throw new RuntimeException('Foto tenda belum tersedia: '.$item['image']);
            }
        }

        DB::transaction(function () use ($catalog): void {
            $category = Category::query()->firstOrCreate(
                ['slug' => 'tenda'],
                ['name' => 'Tenda', 'is_active' => true],
            );

            foreach ($catalog as $item) {
                $product = Product::query()->firstOrNew(['slug' => Str::slug($item['name'])]);

                if (! $product->exists) {
                    $product->stock = 0;
                    $product->is_active = true;
                }

                if (trim((string) $product->description) === '') {
                    $product->description = $item['description'];
                }

                if (isset($item['image'])) {
                    $product->image = $item['image'];
                }

                $product->fill([
                    'category_id' => $category->id,
                    'name' => $item['name'],
                    'price_per_day' => $item['price_per_day'],
                ])->save();
            }
        });

        $this->command?->info('Selesai. Nama, harga, dan deskripsi 7 tenda sesuai daftar telah disimpan.');
        $this->command?->info('Ketujuh foto tenda telah dipasangkan, termasuk Eiger X - Hornbill.');
        $this->command?->info('Stok produk baru: 0. Stok dan foto lain yang sudah diisi tetap dipertahankan.');
    }
}

<?php

namespace Database\Seeders;

use App\Models\Category;
use App\Models\Product;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use RuntimeException;

class AksesorisCatalogSeeder extends Seeder
{
    public function run(): void
    {
        $catalog = [
            ['name' => 'Capitan', 'category' => 'Alat Masak', 'price_per_day' => 2000, 'extension' => 'jpg'],
            ['name' => 'Cooking Set', 'category' => 'Alat Masak', 'price_per_day' => 10000, 'extension' => 'png'],
            ['name' => 'Gas + Tabung', 'category' => 'Alat Masak', 'price_per_day' => 15000, 'extension' => 'jpg'],
            ['name' => 'Gas Portable Baru', 'category' => 'Alat Masak', 'price_per_day' => 20000, 'extension' => 'jpg'],
            ['name' => 'Gas Refill', 'category' => 'Alat Masak', 'price_per_day' => 8000, 'extension' => 'jpg'],
            ['name' => 'Gelas', 'category' => 'Alat Masak', 'price_per_day' => 2000, 'extension' => 'jpg'],
            ['name' => 'Kompor Koper', 'category' => 'Alat Masak', 'price_per_day' => 15000, 'extension' => 'jpg'],
            ['name' => 'Kompor Kotak', 'category' => 'Alat Masak', 'price_per_day' => 7000, 'extension' => 'jpg'],
            ['name' => 'Kompor Windproof', 'category' => 'Alat Masak', 'price_per_day' => 8000, 'extension' => 'png'],
            ['name' => '2 Kursi + Meja + 1 Tripod Bluetooth', 'category' => 'Alat Piknik', 'price_per_day' => 50000, 'extension' => 'png'],
            ['name' => '2 Kursi + Meja', 'category' => 'Alat Piknik', 'price_per_day' => 35000, 'extension' => 'png'],
            ['name' => '2 Kursi', 'category' => 'Alat Piknik', 'price_per_day' => 18000, 'extension' => 'jpeg'],
            ['name' => 'Kursi', 'category' => 'Alat Piknik', 'price_per_day' => 10000, 'extension' => 'jpg'],
            ['name' => 'Tripod Bluetooth', 'category' => 'Alat Piknik', 'price_per_day' => 15000, 'extension' => 'jpg'],
            ['name' => 'Headlamp', 'category' => 'Penerangan', 'price_per_day' => 5000, 'extension' => 'jpg'],
            ['name' => 'Lampu Bakpao', 'category' => 'Penerangan', 'price_per_day' => 5000, 'extension' => 'jpg'],
            ['name' => 'Lampu Lentera', 'category' => 'Penerangan', 'price_per_day' => 8000, 'extension' => 'jpg'],
            ['name' => 'Kupluk & Syal', 'category' => 'Topi', 'price_per_day' => 10000, 'extension' => 'jpg'],
            ['name' => 'Kupluk Eiger', 'category' => 'Topi', 'price_per_day' => 7000, 'extension' => 'jpg'],
            ['name' => 'Kupluk', 'category' => 'Topi', 'price_per_day' => 5000, 'extension' => 'jpg'],
            ['name' => 'Topi Gunung Antarestar', 'category' => 'Topi', 'price_per_day' => 5000, 'extension' => 'png'],
            ['name' => 'Topi Gunung Arei', 'category' => 'Topi', 'price_per_day' => 8000, 'extension' => 'jpg'],
            ['name' => 'Topi Gunung Eiger', 'category' => 'Topi', 'price_per_day' => 10000, 'extension' => 'png'],
            ['name' => 'Topi Rimba Antarestar', 'category' => 'Topi', 'price_per_day' => 6000, 'extension' => 'png'],
            ['name' => 'Topi Rimba Eiger', 'category' => 'Topi', 'price_per_day' => 12000, 'extension' => 'jpeg'],
            ['name' => 'Topi Zarventure', 'category' => 'Topi', 'price_per_day' => 5000, 'extension' => 'jpg'],
        ];

        foreach ($catalog as &$item) {
            $item['slug'] = Str::slug($item['name']);
            $item['image'] = 'products/aksesoris/'.$item['slug'].'.'.$item['extension'];

            if (! Storage::disk('public')->exists($item['image'])) {
                throw new RuntimeException('Foto aksesoris belum tersedia: '.$item['image']);
            }
        }
        unset($item);

        DB::transaction(function () use ($catalog): void {
            foreach ($catalog as $item) {
                $category = Category::query()->firstOrCreate(
                    ['slug' => Str::slug($item['category'])],
                    ['name' => $item['category'], 'is_active' => true],
                );
                $product = Product::query()->firstOrNew(['slug' => $item['slug']]);

                if (! $product->exists) {
                    $product->stock = 4;
                    $product->is_active = true;
                }

                $product->fill([
                    'category_id' => $category->id,
                    'name' => $item['name'],
                    'price_per_day' => $item['price_per_day'],
                    'image' => $item['image'],
                ])->save();
            }
        });

        $this->command?->info('Selesai. Foto dan harga 26 aksesoris telah diperbarui. Stok produk baru: 4.');
    }
}

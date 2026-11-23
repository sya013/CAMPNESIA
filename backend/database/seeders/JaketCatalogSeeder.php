<?php

namespace Database\Seeders;

use App\Models\Category;
use App\Models\Product;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use RuntimeException;

class JaketCatalogSeeder extends Seeder
{
    public function run(): void
    {
        $catalog = [
            ['name' => 'Jaket Windproof', 'price_per_day' => 15000, 'extension' => 'jpg'],
            ['name' => 'Jaket UV', 'price_per_day' => 15000, 'extension' => 'jpg'],
            ['name' => 'Jaket Sherpa Eiger', 'price_per_day' => 20000, 'extension' => 'jpg'],
            ['name' => 'Jaket Gropcore', 'price_per_day' => 15000, 'extension' => 'jpg'],
            ['name' => 'Jaket Eiger', 'price_per_day' => 18000, 'extension' => 'jpeg'],
            ['name' => 'Jaket Dakron', 'price_per_day' => 11000, 'extension' => 'jpg'],
            ['name' => 'Jaket Anak', 'price_per_day' => 12000, 'extension' => 'jpg'],
        ];

        foreach ($catalog as &$item) {
            $item['slug'] = Str::slug($item['name']);
            $item['image'] = 'products/jaket/'.$item['slug'].'.'.$item['extension'];

            if (! Storage::disk('public')->exists($item['image'])) {
                throw new RuntimeException('Foto jaket belum tersedia: '.$item['image']);
            }
        }
        unset($item);

        DB::transaction(function () use ($catalog): void {
            $category = Category::query()->firstOrCreate(
                ['slug' => 'jaket'],
                ['name' => 'Jaket', 'is_active' => true],
            );

            foreach ($catalog as $item) {
                $product = Product::query()->firstOrNew(['slug' => $item['slug']]);

                if (! $product->exists) {
                    $product->stock = 0;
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

        $this->command?->info('Selesai. Foto dan harga 7 jaket telah diperbarui. Stok produk baru: 0.');
    }
}

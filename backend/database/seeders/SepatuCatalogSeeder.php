<?php

namespace Database\Seeders;

use App\Models\Category;
use App\Models\Product;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use RuntimeException;

class SepatuCatalogSeeder extends Seeder
{
    public function run(): void
    {
        $catalog = [
            ['name' => 'Sepatu Tracking', 'price_per_day' => 20000, 'extension' => 'png'],
            ['name' => 'Sepatu Salomon', 'price_per_day' => 60000, 'extension' => 'png'],
            ['name' => 'Sandal Gunung', 'price_per_day' => 20000, 'extension' => 'png'],
            ['name' => 'Sepatu Eiger', 'price_per_day' => 40000, 'extension' => 'jpg'],
            ['name' => 'Sepatu Trail Run', 'price_per_day' => 40000, 'extension' => 'jpg'],
        ];

        foreach ($catalog as &$item) {
            $item['slug'] = Str::slug($item['name']);
            $item['image'] = 'products/sepatu/'.$item['slug'].'.'.$item['extension'];

            if (! Storage::disk('public')->exists($item['image'])) {
                throw new RuntimeException('Foto sepatu belum tersedia: '.$item['image']);
            }
        }
        unset($item);

        DB::transaction(function () use ($catalog): void {
            $category = Category::query()->firstOrCreate(
                ['slug' => 'sepatu'],
                ['name' => 'Sepatu', 'is_active' => true],
            );

            foreach ($catalog as $item) {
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

        $this->command?->info('Selesai. Foto dan harga 5 sepatu telah diperbarui. Stok produk baru: 4.');
    }
}

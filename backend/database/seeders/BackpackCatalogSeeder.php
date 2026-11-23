<?php

namespace Database\Seeders;

use App\Models\Category;
use App\Models\Product;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use RuntimeException;

class BackpackCatalogSeeder extends Seeder
{
    public function run(): void
    {
        $catalog = [
            ['name' => 'Daypack 10 L Arei', 'price_per_day' => 12000, 'extension' => 'png'],
            ['name' => 'Hydropack Zarventure', 'price_per_day' => 15000, 'extension' => 'jpeg'],
            ['name' => 'Hydropack Greenforest', 'price_per_day' => 15000, 'extension' => 'jpg'],
            ['name' => 'Hydropack', 'price_per_day' => 12000, 'extension' => 'jpg'],
            ['name' => 'Daypack 10 L Eiger', 'price_per_day' => 10000, 'extension' => 'jpg'],
            ['name' => 'Daypack 16 L Crux Eiger', 'price_per_day' => 14000, 'extension' => 'jpg'],
            ['name' => 'Backpack 18 L Eiger', 'price_per_day' => 17000, 'extension' => 'jpg'],
            ['name' => 'Backpack 35 L Zarventure', 'price_per_day' => 17000, 'extension' => 'jpg'],
        ];

        foreach ($catalog as &$item) {
            $item['slug'] = Str::slug($item['name']);
            $item['image'] = 'products/backpack/'.$item['slug'].'.'.$item['extension'];

            if (! Storage::disk('public')->exists($item['image'])) {
                throw new RuntimeException('Foto backpack belum tersedia: '.$item['image']);
            }
        }
        unset($item);

        DB::transaction(function () use ($catalog): void {
            $category = Category::query()->firstOrCreate(
                ['slug' => 'backpack'],
                ['name' => 'Backpack', 'is_active' => true],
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

        $this->command?->info('Selesai. Foto dan harga 8 backpack telah diperbarui. Stok produk baru: 0.');
    }
}

<?php

namespace Database\Seeders;

use App\Models\Category;
use App\Models\Product;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use RuntimeException;

class CarrierCatalogSeeder extends Seeder
{
    public function run(): void
    {
        $catalog = [
            ['name' => 'Carrier 60 L Zarventure Merbabu', 'price_per_day' => 22000, 'extension' => 'jpg'],
            ['name' => 'Carrier 80 L Zarventure Miravales', 'price_per_day' => 25000, 'extension' => 'jpg'],
            ['name' => 'Carrier 60 L Arei Toba', 'price_per_day' => 23000, 'extension' => 'png'],
            ['name' => 'Carrier 35 L Arei Toba', 'price_per_day' => 18000, 'extension' => 'webp'],
            ['name' => 'Carrier 45 L Eiger Phallanget', 'price_per_day' => 23000, 'extension' => 'jpg'],
            ['name' => 'Carrier 45 L Eiger Rhinos NG', 'price_per_day' => 30000, 'extension' => 'jpg'],
            ['name' => 'Carrier 45 L Eiger Streamline', 'price_per_day' => 20000, 'extension' => 'jpg'],
            ['name' => 'Carrier 45 L Zarventure Walter', 'price_per_day' => 18000, 'extension' => 'jpg'],
            ['name' => 'Carrier 60 L Arei Atmos', 'price_per_day' => 20000, 'extension' => 'jpg'],
            ['name' => 'Carrier 35 L Eiger Phallanger', 'price_per_day' => 20000, 'extension' => 'jpg'],
        ];

        foreach ($catalog as &$item) {
            $item['slug'] = Str::slug($item['name']);
            $item['image'] = 'products/carrier/'.$item['slug'].'.'.$item['extension'];

            if (! Storage::disk('public')->exists($item['image'])) {
                throw new RuntimeException('Foto carrier belum tersedia: '.$item['image']);
            }
        }
        unset($item);

        DB::transaction(function () use ($catalog): void {
            $category = Category::query()->firstOrCreate(
                ['slug' => 'carrier'],
                ['name' => 'Carrier', 'is_active' => true],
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

        $this->command?->info('Selesai. Foto dan harga 10 carrier telah diperbarui. Stok produk baru: 0.');
    }
}

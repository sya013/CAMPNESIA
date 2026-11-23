<?php

namespace Database\Seeders;

use App\Models\Category;
use App\Models\Product;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use RuntimeException;

class AlatPendukungCatalogSeeder extends Seeder
{
    public function run(): void
    {
        $catalog = [
            ['name' => 'Rain Bag Cover 60 L', 'price_per_day' => 5000, 'extension' => 'jpg'],
            ['name' => 'Sarung Tangan', 'price_per_day' => 5000, 'extension' => 'jpg'],
            ['name' => 'Termos', 'price_per_day' => 5000, 'extension' => 'jpg'],
            ['name' => 'Tiang Flysheet', 'price_per_day' => 9000, 'extension' => 'jpg'],
            ['name' => 'Tracking Pole (Decathlon)', 'price_per_day' => 10000, 'extension' => 'jpg'],
            ['name' => 'Tracking Pole (Naturehike)', 'price_per_day' => 10000, 'extension' => 'jpg'],
            ['name' => 'Tempat Telur', 'price_per_day' => 3000, 'extension' => 'jpg'],
            ['name' => 'Sleeping Bag Ultralight', 'price_per_day' => 10000, 'extension' => 'jpg'],
            ['name' => 'Sleeping Bag Polar Bulu', 'price_per_day' => 10000, 'extension' => 'png'],
            ['name' => 'Sleeping Bag Mummy', 'price_per_day' => 12000, 'extension' => 'png'],
            ['name' => 'Rompi Vester', 'price_per_day' => 15000, 'extension' => 'jpg'],
            ['name' => 'Rain Bag Cover 30 L', 'price_per_day' => 3000, 'extension' => 'jpg'],
            ['name' => 'Matras Spons', 'price_per_day' => 4000, 'extension' => 'png'],
            ['name' => 'Matras Alumunium Foil', 'price_per_day' => 8000, 'extension' => 'jpg'],
            ['name' => 'Kantong Air Minum Portable', 'price_per_day' => 6000, 'extension' => 'jpg'],
            ['name' => 'Kacamata Las (SCVN)', 'price_per_day' => 5000, 'extension' => 'jpg'],
            ['name' => 'Kacamata Biasa', 'price_per_day' => 5000, 'extension' => 'jpg'],
            ['name' => 'Hammock Zarventure', 'price_per_day' => 10000, 'extension' => 'jpg'],
            ['name' => 'Hammock Credifox', 'price_per_day' => 10000, 'extension' => 'jpg'],
            ['name' => 'Foot Warmer', 'price_per_day' => 15000, 'extension' => 'jpg'],
            ['name' => 'Flysheet 3x4', 'price_per_day' => 12000, 'extension' => 'jpeg'],
            ['name' => 'Emergency Blanket', 'price_per_day' => 12000, 'extension' => 'png'],
            ['name' => 'Body Warmer', 'price_per_day' => 15000, 'extension' => 'jpg'],
            ['name' => 'Baselayer', 'price_per_day' => 15000, 'extension' => 'jpg'],
            ['name' => 'Baterai', 'price_per_day' => 3000, 'extension' => 'jpg'],
            ['name' => 'Flysheet 2x3', 'price_per_day' => 10000, 'extension' => 'jpg'],
            ['name' => 'Footprint', 'price_per_day' => 10000, 'extension' => 'jpg'],
            ['name' => 'Jas Hujan Ponco', 'price_per_day' => 10000, 'extension' => 'jpg'],
            ['name' => 'Kacamata Running', 'price_per_day' => 5000, 'extension' => 'jpg'],
            ['name' => 'Rain Bag Cover 40 L', 'price_per_day' => 4000, 'extension' => 'jpg'],
        ];

        foreach ($catalog as &$item) {
            $item['slug'] = Str::slug($item['name']);
            $item['image'] = 'products/alat-pendukung/'.$item['slug'].'.'.$item['extension'];

            if (! Storage::disk('public')->exists($item['image'])) {
                throw new RuntimeException('Foto alat pendukung belum tersedia: '.$item['image']);
            }
        }
        unset($item);

        DB::transaction(function () use ($catalog): void {
            $category = Category::query()->firstOrCreate(
                ['slug' => 'alat-pendukung'],
                ['name' => 'Alat Pendukung', 'is_active' => true],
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

        $this->command?->info('Selesai. Foto dan harga 30 alat pendukung telah diperbarui. Stok produk baru: 4.');
    }
}

<?php

namespace Database\Seeders;

use App\Models\Category;
use App\Models\Product;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use RuntimeException;

class CelanaCatalogSeeder extends Seeder
{
    public function run(): void
    {
        $catalog = [
            ['name' => 'Celana Kain Panjang', 'price_per_day' => 15000, 'extension' => 'png'],
            ['name' => 'Celana Cargo', 'price_per_day' => 15000, 'extension' => 'png'],
            ['name' => 'Celana Pendek', 'price_per_day' => 12000, 'extension' => 'jpg'],
        ];

        foreach ($catalog as &$item) {
            $item['slug'] = Str::slug($item['name']);
            $item['image'] = 'products/celana/'.$item['slug'].'.'.$item['extension'];

            if (! Storage::disk('public')->exists($item['image'])) {
                throw new RuntimeException('Foto celana belum tersedia: '.$item['image']);
            }
        }
        unset($item);

        DB::transaction(function () use ($catalog): void {
            $category = Category::query()->firstOrCreate(
                ['slug' => 'celana'],
                ['name' => 'Celana', 'is_active' => true],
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

        $this->command?->info('Selesai. Foto dan harga 3 celana telah diperbarui. Stok produk baru: 4.');
    }
}

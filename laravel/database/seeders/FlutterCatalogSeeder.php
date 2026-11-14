<?php

namespace Database\Seeders;

use App\Models\Category;
use App\Models\Product;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use RuntimeException;

class FlutterCatalogSeeder extends Seeder
{
    public function run(): void
    {
        $catalog = [
            [
                'name' => 'Tenda Camping 4 Orang',
                'category' => 'Tenda',
                'price_per_day' => 75000,
                'stock' => 8,
                'description' => 'Tenda dome tahan air dengan kapasitas hingga empat orang.',
                'photo' => '1722607731903-8acef3480796',
            ],
            [
                'name' => 'Carrier Gunung 60L',
                'category' => 'Carrier',
                'price_per_day' => 45000,
                'stock' => 12,
                'description' => 'Carrier ergonomis 60 liter untuk perjalanan mendaki.',
                'photo' => '1721804979141-fe6c884b690b',
            ],
            [
                'name' => 'Sleeping Bag',
                'category' => 'Perlengkapan Tidur',
                'price_per_day' => 25000,
                'stock' => 15,
                'description' => 'Kantong tidur hangat dan ringan untuk berkemah.',
                'photo' => '1698731048404-1c12d7189e48',
            ],
            [
                'name' => 'Kompor Portable',
                'category' => 'Aksesori',
                'price_per_day' => 30000,
                'stock' => 6,
                'description' => 'Kompor gas portable ringkas untuk kebutuhan memasak di alam.',
                'photo' => '1768146336032-c1ead0b55d34',
            ],
        ];

        $prepared = [];

        foreach ($catalog as $item) {
            $slug = Str::slug($item['name']);

            if (Product::query()->where('slug', $slug)->exists()) {
                $this->command?->info('Sudah ada, dilewati: '.$item['name']);

                continue;
            }

            $this->command?->info('Mengunduh foto: '.$item['name']);

            $response = Http::connectTimeout(10)
                ->timeout(30)
                ->get('https://images.unsplash.com/photo-'.$item['photo'], [
                    'auto' => 'format',
                    'fit' => 'crop',
                    'w' => 900,
                    'q' => 80,
                ])
                ->throw();

            $mime = strtolower(trim(explode(';', $response->header('Content-Type') ?? '')[0]));
            $extension = match ($mime) {
                'image/jpeg' => 'jpg',
                'image/png' => 'png',
                'image/webp' => 'webp',
                default => throw new RuntimeException('Format foto tidak didukung: '.$item['name']),
            };

            $imagePath = 'products/flutter-catalog/'.$slug.'.'.$extension;

            if (! Storage::disk('public')->put($imagePath, $response->body())) {
                throw new RuntimeException('Gagal menyimpan foto: '.$item['name']);
            }

            $prepared[] = [...$item, 'slug' => $slug, 'image' => $imagePath];
        }

        $created = DB::transaction(function () use ($prepared): int {
            $count = 0;

            foreach ($prepared as $item) {
                $category = Category::query()->firstOrCreate(
                    ['slug' => Str::slug($item['category'])],
                    ['name' => $item['category'], 'is_active' => true],
                );

                $product = Product::query()->firstOrCreate(
                    ['slug' => $item['slug']],
                    [
                        'category_id' => $category->id,
                        'name' => $item['name'],
                        'description' => $item['description'],
                        'price_per_day' => $item['price_per_day'],
                        'stock' => $item['stock'],
                        'image' => $item['image'],
                        'is_active' => true,
                    ],
                );

                if ($product->wasRecentlyCreated) {
                    $count++;
                }
            }

            return $count;
        });

        $this->command?->info('Selesai. Produk baru yang diimpor: '.$created);
    }
}

<?php

namespace Database\Seeders;

use App\Models\Product;
use App\Models\RentalPackage;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use RuntimeException;

class RentalPackageSeeder extends Seeder
{
    public function run(): void
    {
        $packages = [
            [
                'name' => 'Paket Camping Pemula',
                'slug' => 'paket-camping-pemula',
                'description' => 'Paket perlengkapan dasar untuk menemani pengalaman camping pertama dengan lebih praktis.',
                'capacity' => 1,
                'image' => 'rental-packages/paket-pemula.png',
                'sort_order' => 1,
                'items' => [
                    'tenda-camping-4-orang' => 1,
                    'carrier-gunung-60l' => 1,
                    'sleeping-bag' => 1,
                    'kompor-portable' => 1,
                ],
            ],
            [
                'name' => 'Paket Camping Berdua',
                'slug' => 'paket-camping-berdua',
                'description' => 'Paket camping untuk dua orang dengan perlengkapan yang sesuai untuk berpetualang bersama.',
                'capacity' => 2,
                'image' => 'rental-packages/paket-berdua.png',
                'sort_order' => 2,
                'items' => [
                    'tenda-camping-4-orang' => 1,
                    'carrier-gunung-60l' => 2,
                    'sleeping-bag' => 2,
                    'kompor-portable' => 1,
                ],
            ],
            [
                'name' => 'Paket Camping Kelompok',
                'slug' => 'paket-camping-kelompok',
                'description' => 'Paket perlengkapan camping untuk empat orang yang cocok digunakan bersama teman, keluarga, atau komunitas.',
                'capacity' => 4,
                'image' => 'rental-packages/paket-kelompok.png',
                'sort_order' => 3,
                'items' => [
                    'tenda-camping-4-orang' => 2,
                    'carrier-gunung-60l' => 4,
                    'sleeping-bag' => 4,
                    'kompor-portable' => 2,
                ],
            ],
        ];

        DB::transaction(function () use ($packages): void {
            foreach ($packages as $data) {
                $products = [];

                foreach ($data['items'] as $slug => $quantity) {
                    $product = Product::query()
                        ->where('slug', $slug)
                        ->where('is_active', true)
                        ->whereHas('category', function ($query) {
                            $query->where('is_active', true);
                        })
                        ->first();

                    if (! $product) {
                        throw new RuntimeException(
                            'Produk paket tidak ditemukan atau tidak aktif: '.$slug
                        );
                    }

                    $products[$product->id] = [
                        'quantity' => $quantity,
                    ];
                }

                $package = RentalPackage::query()->updateOrCreate(
                    ['slug' => $data['slug']],
                    [
                        'name' => $data['name'],
                        'description' => $data['description'],
                        'capacity' => $data['capacity'],
                        'image' => $data['image'],
                        'is_active' => true,
                        'sort_order' => $data['sort_order'],
                    ]
                );

                $package->products()->sync($products);

                $this->command?->info(
                    'Paket berhasil disimpan: '.$package->name
                );
            }
        });

        $this->command?->info(
            'Selesai. Tiga paket camping berhasil disimpan.'
        );
    }
}
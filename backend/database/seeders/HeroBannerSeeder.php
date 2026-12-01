<?php

namespace Database\Seeders;

use App\Models\HeroBanner;
use Illuminate\Database\Seeder;

class HeroBannerSeeder extends Seeder
{
    public function run(): void
    {
        $banners = [
            [
                'category' => 'REKOMENDASI CAMPING',
                'title' => 'Petualangan dimulai di sini!',
                'description' => 'Jelajahi alam bersama CampNesia.',
                'image_asset' => 'assets/images/hero_camping.png',
                'image_url' => null,
                'button_text' => 'Jelajahi Sekarang',
                'action' => 'recommendations',
                'sort_order' => 1,
                'is_active' => true,
            ],
            [
                'category' => 'DESTINASI UNGGULAN',
                'title' => 'Temukan keindahan alam Indonesia',
                'description' => 'Temukan inspirasi untuk petualangan berikutnya.',
                'image_asset' => 'assets/images/hero_destination.png',
                'image_url' => null,
                'button_text' => 'Lihat Destinasi',
                'action' => 'destinations',
                'sort_order' => 2,
                'is_active' => true,
            ],
            [
                'category' => 'PERLENGKAPAN CAMPING',
                'title' => 'Siap untuk petualanganmu?',
                'description' => 'Lengkapi kebutuhan camping dengan praktis.',
                'image_asset' => 'assets/images/hero_equipment.png',
                'image_url' => null,
                'button_text' => 'Lihat Perlengkapan',
                'action' => 'catalog',
                'sort_order' => 3,
                'is_active' => true,
            ],
        ];

        foreach ($banners as $banner) {
            HeroBanner::query()->firstOrCreate(
                ['action' => $banner['action']],
                $banner,
            );
        }

        $this->command?->info(
            'Seeder Hero Banner berhasil dijalankan.'
        );
    }
}
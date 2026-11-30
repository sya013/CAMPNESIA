<?php

namespace Database\Seeders;

use App\Models\Product;
use Illuminate\Database\Seeder;

class DestinationRecommendationSeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        // Bersihkan rekomendasi lama agar tidak tersisa 3 item
        Product::query()->update(['recommended_for' => null]);

        $recommendations = [
            // Masing-masing tujuan mendapat tepat 2 rekomendasi
            'tenda-camping-4-orang' => ['gunung', 'pantai'],
            'carrier-gunung-60l'    => ['gunung'],
            'kompor-portable'       => ['pantai', 'piknik'],
            'sleeping-bag'          => ['piknik'],

            // Cadangan jika seeder katalog lainnya dijalankan nanti
            'carrier-60-l-arei-toba'      => ['gunung'],
            'sleeping-bag-ultralight'     => ['gunung'],
            'matras-spons'                => ['gunung'],
            'jaket-windproof'             => ['gunung'],
            'sepatu-tracking'             => ['gunung'],
            'headlamp'                    => ['gunung'],
            'jas-hujan-ponco'             => ['gunung'],
            'tracking-pole-decathlon'     => ['gunung'],
            'flysheet-3x4'                => ['pantai', 'piknik'],
            'kursi'                       => ['pantai', 'piknik'],
            'topi-rimba-antarestar'       => ['pantai'],
            'kantong-air-minum-portable'  => ['gunung', 'pantai', 'piknik'],
            'hammock-zarventure'          => ['pantai', 'piknik'],
            '2-kursi-meja'                => ['piknik'],
            'cooking-set'                 => ['piknik'],
            'gelas'                       => ['pantai', 'piknik'],
            'lampu-lentera'               => ['piknik'],
        ];

        foreach ($recommendations as $slug => $destinations) {
            $product = Product::query()->where('slug', $slug)->first();
            if ($product) {
                $product->update(['recommended_for' => $destinations]);
            }
        }
    }
}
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
        $recommendations = [
            'tenda-camping-4-orang' => ['gunung'],
            'carrier-60-l-arei-toba' => ['gunung'],
            'sleeping-bag-ultralight' => ['gunung'],
            'matras-spons' => ['gunung'],
            'jaket-windproof' => ['gunung'],
            'sepatu-tracking' => ['gunung'],
            'headlamp' => ['gunung'],
            'jas-hujan-ponco' => ['gunung'],
            'tracking-pole-decathlon' => ['gunung'],
            'flysheet-3x4' => ['pantai', 'piknik'],
            'kursi' => ['pantai', 'piknik'],
            'topi-rimba-antarestar' => ['pantai'],
            'kantong-air-minum-portable' => ['gunung', 'pantai', 'piknik'],
            'hammock-zarventure' => ['pantai', 'piknik'],
            '2-kursi-meja' => ['piknik'],
            'cooking-set' => ['piknik'],
            'gelas' => ['pantai', 'piknik'],
            'lampu-lentera' => ['piknik'],
        ];

        foreach ($recommendations as $slug => $destinations) {
            $product = Product::query()->where('slug', $slug)->whereNull('recommended_for')->first();
            if ($product) {
                $product->update(['recommended_for' => $destinations]);
            }
        }
    }
}

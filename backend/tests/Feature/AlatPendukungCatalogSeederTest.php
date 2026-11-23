<?php

namespace Tests\Feature;

use App\Models\Product;
use Database\Seeders\AlatPendukungCatalogSeeder;
use Illuminate\Foundation\Testing\LazilyRefreshDatabase;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class AlatPendukungCatalogSeederTest extends TestCase
{
    use LazilyRefreshDatabase;

    public function test_support_equipment_has_supplied_prices_photos_and_four_units_of_stock(): void
    {
        $this->seed(AlatPendukungCatalogSeeder::class);

        $expectedPrices = [
            'Rain Bag Cover 60 L' => 5000,
            'Sarung Tangan' => 5000,
            'Termos' => 5000,
            'Tiang Flysheet' => 9000,
            'Tracking Pole (Decathlon)' => 10000,
            'Tracking Pole (Naturehike)' => 10000,
            'Tempat Telur' => 3000,
            'Sleeping Bag Ultralight' => 10000,
            'Sleeping Bag Polar Bulu' => 10000,
            'Sleeping Bag Mummy' => 12000,
            'Rompi Vester' => 15000,
            'Rain Bag Cover 30 L' => 3000,
            'Matras Spons' => 4000,
            'Matras Alumunium Foil' => 8000,
            'Kantong Air Minum Portable' => 6000,
            'Kacamata Las (SCVN)' => 5000,
            'Kacamata Biasa' => 5000,
            'Hammock Zarventure' => 10000,
            'Hammock Credifox' => 10000,
            'Foot Warmer' => 15000,
            'Flysheet 3x4' => 12000,
            'Emergency Blanket' => 12000,
            'Body Warmer' => 15000,
            'Baselayer' => 15000,
            'Baterai' => 3000,
            'Flysheet 2x3' => 10000,
            'Footprint' => 10000,
            'Jas Hujan Ponco' => 10000,
            'Kacamata Running' => 5000,
            'Rain Bag Cover 40 L' => 4000,
        ];

        $response = $this->getJson('/api/v1/products?per_page=100')
            ->assertOk()->assertJsonCount(30, 'data');

        foreach ($response->json('data') as $product) {
            $this->assertSame($expectedPrices[$product['name']], $product['price_per_day']);
            $this->assertSame(4, $product['stock']);
            $this->assertSame('Alat Pendukung', $product['category']['name']);
            $this->assertSame(url('/storage/'.$product['image']), $product['image_url']);
            $this->assertNotFalse(getimagesize(Storage::disk('public')->path($product['image'])));
        }

        $this->assertDatabaseMissing('products', ['slug' => 'jas-hujan-atas-bawah']);
    }

    public function test_reimport_updates_prices_without_duplicates_or_changing_existing_inventory(): void
    {
        $supportProduct = Product::factory()->create([
            'slug' => 'rain-bag-cover-60-l', 'price_per_day' => 99000,
            'stock' => 7, 'is_active' => false, 'description' => 'Barang milik toko.',
        ]);
        $unrelatedProduct = Product::factory()->create(['stock' => 4]);
        $originalProduct = $unrelatedProduct->fresh()->getAttributes();

        $this->seed(AlatPendukungCatalogSeeder::class);
        $this->seed(AlatPendukungCatalogSeeder::class);

        $this->assertDatabaseCount('products', 31);
        $this->assertSame(5000, $supportProduct->fresh()->price_per_day);
        $this->assertSame(7, $supportProduct->fresh()->stock);
        $this->assertFalse($supportProduct->fresh()->is_active);
        $this->assertSame('Barang milik toko.', $supportProduct->fresh()->description);
        $this->assertSame($originalProduct, $unrelatedProduct->fresh()->getAttributes());
    }
}

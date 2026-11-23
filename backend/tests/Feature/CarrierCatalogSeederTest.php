<?php

namespace Tests\Feature;

use App\Models\Product;
use Database\Seeders\CarrierCatalogSeeder;
use Illuminate\Foundation\Testing\LazilyRefreshDatabase;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class CarrierCatalogSeederTest extends TestCase
{
    use LazilyRefreshDatabase;

    public function test_carriers_have_supplied_prices_and_accessible_photos(): void
    {
        $this->seed(CarrierCatalogSeeder::class);

        $expectedPrices = [
            'Carrier 60 L Zarventure Merbabu' => 22000,
            'Carrier 80 L Zarventure Miravales' => 25000,
            'Carrier 60 L Arei Toba' => 23000,
            'Carrier 35 L Arei Toba' => 18000,
            'Carrier 45 L Eiger Phallanget' => 23000,
            'Carrier 45 L Eiger Rhinos NG' => 30000,
            'Carrier 45 L Eiger Streamline' => 20000,
            'Carrier 45 L Zarventure Walter' => 18000,
            'Carrier 60 L Arei Atmos' => 20000,
            'Carrier 35 L Eiger Phallanger' => 20000,
        ];

        $response = $this->getJson('/api/v1/products?search=Carrier&per_page=15')
            ->assertOk()->assertJsonCount(10, 'data');

        foreach ($response->json('data') as $product) {
            $this->assertSame($expectedPrices[$product['name']], $product['price_per_day']);
            $this->assertSame(0, $product['stock']);
            $this->assertSame('Carrier', $product['category']['name']);
            $this->assertSame(url('/storage/'.$product['image']), $product['image_url']);
            $this->assertNotFalse(getimagesize(Storage::disk('public')->path($product['image'])));
        }
    }

    public function test_reimport_updates_prices_without_duplicates_or_changing_existing_stock(): void
    {
        $product = Product::factory()->create([
            'slug' => 'carrier-60-l-zarventure-merbabu',
            'price_per_day' => 99000,
            'stock' => 7,
            'is_active' => false,
            'description' => 'Deskripsi yang sudah diisi admin.',
        ]);

        $this->seed(CarrierCatalogSeeder::class);
        $this->seed(CarrierCatalogSeeder::class);

        $this->assertDatabaseCount('products', 10);
        $this->assertSame(22000, $product->fresh()->price_per_day);
        $this->assertSame(7, $product->fresh()->stock);
        $this->assertFalse($product->fresh()->is_active);
        $this->assertSame('Deskripsi yang sudah diisi admin.', $product->fresh()->description);
    }
}

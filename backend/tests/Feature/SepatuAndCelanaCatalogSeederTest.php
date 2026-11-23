<?php

namespace Tests\Feature;

use App\Models\Product;
use Database\Seeders\CelanaCatalogSeeder;
use Database\Seeders\SepatuCatalogSeeder;
use Illuminate\Foundation\Testing\LazilyRefreshDatabase;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class SepatuAndCelanaCatalogSeederTest extends TestCase
{
    use LazilyRefreshDatabase;

    public function test_shoes_and_trousers_have_supplied_prices_photos_and_four_units_of_stock(): void
    {
        $this->seed([SepatuCatalogSeeder::class, CelanaCatalogSeeder::class]);

        $expectedPrices = [
            'Sepatu Tracking' => 20000,
            'Sepatu Salomon' => 60000,
            'Sandal Gunung' => 20000,
            'Sepatu Eiger' => 40000,
            'Sepatu Trail Run' => 40000,
            'Celana Kain Panjang' => 15000,
            'Celana Cargo' => 15000,
            'Celana Pendek' => 12000,
        ];

        $response = $this->getJson('/api/v1/products?per_page=15')
            ->assertOk()->assertJsonCount(8, 'data');

        foreach ($response->json('data') as $product) {
            $category = str_starts_with($product['name'], 'Celana') ? 'Celana' : 'Sepatu';
            $this->assertSame($expectedPrices[$product['name']], $product['price_per_day']);
            $this->assertSame(4, $product['stock']);
            $this->assertSame($category, $product['category']['name']);
            $this->assertSame(url('/storage/'.$product['image']), $product['image_url']);
            $this->assertNotFalse(getimagesize(Storage::disk('public')->path($product['image'])));
        }
    }

    public function test_reimport_updates_prices_without_duplicates_or_changing_existing_stock(): void
    {
        $sepatu = Product::factory()->create([
            'slug' => 'sepatu-tracking', 'price_per_day' => 99000,
            'stock' => 7, 'is_active' => false, 'description' => 'Sepatu milik toko.',
        ]);
        $celana = Product::factory()->create([
            'slug' => 'celana-cargo', 'price_per_day' => 99000,
            'stock' => 4, 'is_active' => false, 'description' => 'Celana milik toko.',
        ]);
        $carrier = Product::factory()->create(['name' => 'Carrier existing', 'stock' => 4]);
        $originalCarrier = $carrier->fresh()->getAttributes();

        $this->seed([SepatuCatalogSeeder::class, CelanaCatalogSeeder::class]);
        $this->seed([SepatuCatalogSeeder::class, CelanaCatalogSeeder::class]);

        $this->assertDatabaseCount('products', 9);
        $this->assertSame(20000, $sepatu->fresh()->price_per_day);
        $this->assertSame(7, $sepatu->fresh()->stock);
        $this->assertFalse($sepatu->fresh()->is_active);
        $this->assertSame('Sepatu milik toko.', $sepatu->fresh()->description);
        $this->assertSame(15000, $celana->fresh()->price_per_day);
        $this->assertSame(4, $celana->fresh()->stock);
        $this->assertFalse($celana->fresh()->is_active);
        $this->assertSame('Celana milik toko.', $celana->fresh()->description);
        $this->assertSame($originalCarrier, $carrier->fresh()->getAttributes());
    }
}

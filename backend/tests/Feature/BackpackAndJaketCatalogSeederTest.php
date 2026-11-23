<?php

namespace Tests\Feature;

use App\Models\Product;
use Database\Seeders\BackpackCatalogSeeder;
use Database\Seeders\JaketCatalogSeeder;
use Illuminate\Foundation\Testing\LazilyRefreshDatabase;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class BackpackAndJaketCatalogSeederTest extends TestCase
{
    use LazilyRefreshDatabase;

    public function test_backpacks_and_jackets_have_supplied_prices_and_accessible_photos(): void
    {
        $this->seed([BackpackCatalogSeeder::class, JaketCatalogSeeder::class]);

        $expectedPrices = [
            'Daypack 10 L Arei' => 12000,
            'Hydropack Zarventure' => 15000,
            'Hydropack Greenforest' => 15000,
            'Hydropack' => 12000,
            'Daypack 10 L Eiger' => 10000,
            'Daypack 16 L Crux Eiger' => 14000,
            'Backpack 18 L Eiger' => 17000,
            'Backpack 35 L Zarventure' => 17000,
            'Jaket Windproof' => 15000,
            'Jaket UV' => 15000,
            'Jaket Sherpa Eiger' => 20000,
            'Jaket Gropcore' => 15000,
            'Jaket Eiger' => 18000,
            'Jaket Dakron' => 11000,
            'Jaket Anak' => 12000,
        ];

        $response = $this->getJson('/api/v1/products?per_page=30')
            ->assertOk()->assertJsonCount(15, 'data');

        foreach ($response->json('data') as $product) {
            $category = str_starts_with($product['name'], 'Jaket') ? 'Jaket' : 'Backpack';
            $this->assertSame($expectedPrices[$product['name']], $product['price_per_day']);
            $this->assertSame(0, $product['stock']);
            $this->assertSame($category, $product['category']['name']);
            $this->assertSame(url('/storage/'.$product['image']), $product['image_url']);
            $this->assertNotFalse(getimagesize(Storage::disk('public')->path($product['image'])));
        }

        $this->assertDatabaseMissing('products', ['slug' => 'jaket-zarventure']);
    }

    public function test_reimport_preserves_stock_status_descriptions_and_unrelated_products(): void
    {
        $backpack = Product::factory()->create([
            'slug' => 'backpack-18-l-eiger', 'price_per_day' => 99000,
            'stock' => 7, 'is_active' => false, 'description' => 'Tas milik toko.',
        ]);
        $jaket = Product::factory()->create([
            'slug' => 'jaket-windproof', 'price_per_day' => 99000,
            'stock' => 4, 'is_active' => false, 'description' => 'Jaket milik toko.',
        ]);
        $carrier = Product::factory()->create(['name' => 'Carrier existing', 'stock' => 12]);
        $originalCarrier = $carrier->fresh()->getAttributes();

        $this->seed([BackpackCatalogSeeder::class, JaketCatalogSeeder::class]);
        $this->seed([BackpackCatalogSeeder::class, JaketCatalogSeeder::class]);

        $this->assertDatabaseCount('products', 16);
        $this->assertSame(17000, $backpack->fresh()->price_per_day);
        $this->assertSame(7, $backpack->fresh()->stock);
        $this->assertFalse($backpack->fresh()->is_active);
        $this->assertSame('Tas milik toko.', $backpack->fresh()->description);
        $this->assertSame(15000, $jaket->fresh()->price_per_day);
        $this->assertSame(4, $jaket->fresh()->stock);
        $this->assertFalse($jaket->fresh()->is_active);
        $this->assertSame('Jaket milik toko.', $jaket->fresh()->description);
        $this->assertSame($originalCarrier, $carrier->fresh()->getAttributes());
    }
}

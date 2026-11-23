<?php

namespace Tests\Feature;

use App\Models\Product;
use Database\Seeders\AksesorisCatalogSeeder;
use Illuminate\Foundation\Testing\LazilyRefreshDatabase;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class AksesorisCatalogSeederTest extends TestCase
{
    use LazilyRefreshDatabase;

    public function test_accessories_are_available_through_the_api_with_supplied_prices_and_photos(): void
    {
        $this->seed(AksesorisCatalogSeeder::class);

        $expectedProducts = [
            'Capitan' => [2000, 'Alat Masak'],
            'Cooking Set' => [10000, 'Alat Masak'],
            'Gas + Tabung' => [15000, 'Alat Masak'],
            'Gas Portable Baru' => [20000, 'Alat Masak'],
            'Gas Refill' => [8000, 'Alat Masak'],
            'Gelas' => [2000, 'Alat Masak'],
            'Kompor Koper' => [15000, 'Alat Masak'],
            'Kompor Kotak' => [7000, 'Alat Masak'],
            'Kompor Windproof' => [8000, 'Alat Masak'],
            '2 Kursi + Meja + 1 Tripod Bluetooth' => [50000, 'Alat Piknik'],
            '2 Kursi + Meja' => [35000, 'Alat Piknik'],
            '2 Kursi' => [18000, 'Alat Piknik'],
            'Kursi' => [10000, 'Alat Piknik'],
            'Tripod Bluetooth' => [15000, 'Alat Piknik'],
            'Headlamp' => [5000, 'Penerangan'],
            'Lampu Bakpao' => [5000, 'Penerangan'],
            'Lampu Lentera' => [8000, 'Penerangan'],
            'Kupluk & Syal' => [10000, 'Topi'],
            'Kupluk Eiger' => [7000, 'Topi'],
            'Kupluk' => [5000, 'Topi'],
            'Topi Gunung Antarestar' => [5000, 'Topi'],
            'Topi Gunung Arei' => [8000, 'Topi'],
            'Topi Gunung Eiger' => [10000, 'Topi'],
            'Topi Rimba Antarestar' => [6000, 'Topi'],
            'Topi Rimba Eiger' => [12000, 'Topi'],
            'Topi Zarventure' => [5000, 'Topi'],
        ];

        $response = $this->getJson('/api/v1/products?per_page=100')
            ->assertOk()->assertJsonCount(26, 'data');

        foreach ($response->json('data') as $product) {
            [$price, $category] = $expectedProducts[$product['name']];
            $this->assertSame($price, $product['price_per_day']);
            $this->assertSame($category, $product['category']['name']);
            $this->assertSame(4, $product['stock']);
            $this->assertSame(url('/storage/'.$product['image']), $product['image_url']);
            $this->assertNotFalse(getimagesize(Storage::disk('public')->path($product['image'])));
        }
    }

    public function test_reimport_preserves_inventory_and_unrelated_products_without_duplicates(): void
    {
        $accessory = Product::factory()->create([
            'slug' => 'cooking-set', 'price_per_day' => 99000,
            'stock' => 7, 'is_active' => false, 'description' => 'Barang milik toko.',
        ]);
        $unrelatedProduct = Product::factory()->create(['stock' => 9]);
        $originalProduct = $unrelatedProduct->fresh()->getAttributes();

        $this->seed(AksesorisCatalogSeeder::class);
        $this->seed(AksesorisCatalogSeeder::class);

        $this->assertDatabaseCount('products', 27);
        $this->assertSame(10000, $accessory->fresh()->price_per_day);
        $this->assertSame(7, $accessory->fresh()->stock);
        $this->assertFalse($accessory->fresh()->is_active);
        $this->assertSame('Barang milik toko.', $accessory->fresh()->description);
        $this->assertSame($originalProduct, $unrelatedProduct->fresh()->getAttributes());
    }
}

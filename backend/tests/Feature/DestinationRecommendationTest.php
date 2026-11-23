<?php

namespace Tests\Feature;

use App\Filament\Resources\Products\Pages\ManageProducts;
use App\Models\Category;
use App\Models\Product;
use App\Models\User;
use Database\Seeders\DestinationRecommendationSeeder;
use Filament\Facades\Filament;
use Illuminate\Foundation\Testing\LazilyRefreshDatabase;
use Livewire\Livewire;
use Tests\TestCase;

class DestinationRecommendationTest extends TestCase
{
    use LazilyRefreshDatabase;

    public function test_api_publishes_destinations_and_keeps_inactive_products_out_of_the_catalog(): void
    {
        $recommended = Product::factory()->create(['recommended_for' => ['gunung', 'pantai']]);
        $ordinary = Product::factory()->create();
        Product::factory()->create(['is_active' => false, 'recommended_for' => ['gunung']]);
        Product::factory()->for(Category::factory()->create(['is_active' => false]))
            ->create(['recommended_for' => ['pantai']]);

        $this->getJson('/api/v1/products')->assertOk()->assertJsonCount(2, 'data');
        $this->getJson('/api/v1/products/'.$recommended->id)->assertOk()
            ->assertJsonPath('data.recommended_for', ['gunung', 'pantai']);
        $this->getJson('/api/v1/products/'.$ordinary->id)->assertOk()
            ->assertJsonPath('data.recommended_for', []);
    }

    public function test_admin_can_create_edit_and_remove_destination_recommendations(): void
    {
        $this->actingAs(User::factory()->create(['role' => 'admin']));
        Filament::setCurrentPanel(Filament::getPanel('admin'));
        $category = Category::factory()->create();
        Livewire::test(ManageProducts::class)->callAction('create', data: [
            'category_id' => $category->id, 'name' => 'Kursi pantai',
            'slug' => 'kursi-pantai', 'stock' => 4, 'price_per_day' => 10000,
            'is_active' => true, 'recommended_for' => ['pantai', 'piknik'],
        ])->assertHasNoActionErrors();
        $product = Product::query()->where('slug', 'kursi-pantai')->firstOrFail();
        $this->assertSame(['pantai', 'piknik'], $product->recommended_for);

        Livewire::test(ManageProducts::class)->callTableAction('edit', $product, data: [
            'recommended_for' => ['gunung'],
        ])->assertHasNoTableActionErrors();
        $this->assertSame(['gunung'], $product->fresh()->recommended_for);

        Livewire::test(ManageProducts::class)->callTableAction('edit', $product, data: [
            'recommended_for' => [],
        ])->assertHasNoTableActionErrors();
        $this->assertSame([], $product->fresh()->recommended_for);
        $this->assertSame(4, $product->fresh()->stock);
    }

    public function test_unknown_recommendation_destinations_are_rejected(): void
    {
        $this->actingAs(User::factory()->create(['role' => 'admin']));
        Filament::setCurrentPanel(Filament::getPanel('admin'));
        $product = Product::factory()->create(['recommended_for' => ['gunung']]);
        Livewire::test(ManageProducts::class)->callTableAction('edit', $product, data: [
            'recommended_for' => ['tujuan-tidak-valid'],
        ])->assertHasTableActionErrors(['recommended_for.0']);
        $this->assertSame(['gunung'], $product->fresh()->recommended_for);
    }

    public function test_initial_recommendations_preserve_admin_choices_and_inventory_on_reimport(): void
    {
        $mountain = Product::factory()->create(['slug' => 'headlamp', 'stock' => 7]);
        $shared = Product::factory()->create(['slug' => 'flysheet-3x4']);
        $custom = Product::factory()->create(['slug' => 'kursi', 'recommended_for' => ['gunung']]);
        $removed = Product::factory()->create(['slug' => 'gelas', 'recommended_for' => []]);
        $this->seed(DestinationRecommendationSeeder::class);
        $this->seed(DestinationRecommendationSeeder::class);

        $this->assertSame(['gunung'], $mountain->fresh()->recommended_for);
        $this->assertSame(7, $mountain->fresh()->stock);
        $this->assertSame(['pantai', 'piknik'], $shared->fresh()->recommended_for);
        $this->assertSame(['gunung'], $custom->fresh()->recommended_for);
        $this->assertSame([], $removed->fresh()->recommended_for);
        $this->assertDatabaseCount('products', 4);
    }
}

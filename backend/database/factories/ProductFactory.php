<?php

namespace Database\Factories;

use App\Models\Category;
use Illuminate\Database\Eloquent\Factories\Factory;

class ProductFactory extends Factory
{
    public function definition(): array
    {
        return ['category_id' => Category::factory(), 'name' => fake()->words(3, true), 'slug' => fake()->unique()->slug(), 'price_per_day' => 50000, 'stock' => 5, 'is_active' => true];
    }
}

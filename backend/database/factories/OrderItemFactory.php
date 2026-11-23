<?php

namespace Database\Factories;

use App\Models\Order;
use App\Models\Product;
use Illuminate\Database\Eloquent\Factories\Factory;

class OrderItemFactory extends Factory
{
    public function definition(): array
    {
        return ['order_id' => Order::factory(), 'product_id' => Product::factory(), 'product_name' => 'Tenda', 'category_name' => 'Camping', 'quantity' => 1, 'price' => 50000, 'rental_days' => 2, 'subtotal' => 100000];
    }
}

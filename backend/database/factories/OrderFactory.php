<?php

namespace Database\Factories;

use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

class OrderFactory extends Factory
{
    public function definition(): array
    {
        return ['user_id' => User::factory(), 'order_number' => 'CMP-'.now()->format('Ymd').'-'.strtoupper(fake()->unique()->bothify('??###')), 'start_date' => today()->addDay(), 'end_date' => today()->addDays(2), 'total_price' => 100000, 'status' => 'pending'];
    }
}

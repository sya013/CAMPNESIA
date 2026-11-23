<?php

namespace Database\Factories;

use App\Models\Order;
use App\Models\Payment;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Payment>
 */
class PaymentFactory extends Factory
{
    /**
     * Define the model's default state.
     *
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'order_id' => Order::factory(), 'request_key' => fake()->uuid(),
            'amount' => 50000, 'proof_path' => 'payment-proofs/test.png', 'status' => 'pending',
            'bank_name' => 'BCA', 'bank_account' => '0001234567', 'bank_holder' => 'CAMPNESIA RENTAL', 'is_demo' => true,
        ];
    }
}

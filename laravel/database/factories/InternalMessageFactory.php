<?php

namespace Database\Factories;

use App\Models\InternalMessage;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<InternalMessage>
 */
class InternalMessageFactory extends Factory
{
    /**
     * Define the model's default state.
     *
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'sender_id' => User::factory()->state(['role' => 'admin']),
            'recipient_id' => User::factory()->state(['role' => 'staff']),
            'subject' => fake()->sentence(4),
            'body' => fake()->paragraph(),
        ];
    }
}

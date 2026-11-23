<?php

namespace Database\Factories;

use App\Models\InternalMessage;
use App\Models\MailboxEntry;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<MailboxEntry>
 */
class MailboxEntryFactory extends Factory
{
    /**
     * Define the model's default state.
     *
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'internal_message_id' => InternalMessage::factory(),
            'user_id' => fn (array $attributes) => InternalMessage::query()->findOrFail($attributes['internal_message_id'])->recipient_id,
            'folder' => 'received',
            'is_starred' => false,
        ];
    }
}

<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\LazilyRefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ProfileAvatarTest extends TestCase
{
    use LazilyRefreshDatabase;

    public function test_customer_can_replace_avatar_and_restore_it_with_profile(): void
    {
        Storage::fake('public');
        $user = User::factory()->create();
        $other = User::factory()->create();
        Sanctum::actingAs($user);
        $this->post('/api/v1/profile', [
            '_method' => 'PUT', 'name' => 'Pelanggan Baru',
            'avatar' => UploadedFile::fake()->image('photo.jpg', 160, 160),
            'user_id' => $other->id,
        ], ['Accept' => 'application/json'])->assertOk()
            ->assertJsonPath('data.name', 'Pelanggan Baru');
        $firstPath = $user->fresh()->avatar_path;
        Storage::disk('public')->assertExists($firstPath);
        $this->getJson('/api/v1/user')->assertOk()
            ->assertJsonPath('data.avatar_url', '/storage/'.$firstPath);
        $this->post('/api/v1/profile', [
            '_method' => 'PUT', 'avatar' => UploadedFile::fake()->image('next.png'),
        ], ['Accept' => 'application/json'])->assertOk();
        Storage::disk('public')->assertMissing($firstPath);
        Storage::disk('public')->assertExists($user->fresh()->avatar_path);
        $this->assertNull($other->fresh()->avatar_path);
    }

    public function test_invalid_or_oversized_photo_is_rejected_without_changing_account(): void
    {
        Storage::fake('public');
        $user = User::factory()->create();
        Sanctum::actingAs($user);
        foreach ([UploadedFile::fake()->create('fake.jpg', 10, 'text/plain'),
            UploadedFile::fake()->image('large.jpg')->size(2049)] as $avatar) {
            $this->post('/api/v1/profile', ['_method' => 'PUT', 'avatar' => $avatar],
                ['Accept' => 'application/json'])->assertUnprocessable()
                ->assertJsonValidationErrors('avatar');
        }
        $this->assertNull($user->fresh()->avatar_path);
        $this->assertSame([], Storage::disk('public')->allFiles('avatars'));
    }

    public function test_upload_requires_authentication(): void
    {
        $this->postJson('/api/v1/profile', ['_method' => 'PUT'])
            ->assertUnauthorized();
    }
}

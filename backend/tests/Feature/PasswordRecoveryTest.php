<?php

namespace Tests\Feature;

use App\Models\User;
use App\Notifications\ResetCustomerPassword;
use Illuminate\Foundation\Testing\LazilyRefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Notification;
use Illuminate\Support\Facades\Password;
use Symfony\Component\Mailer\Exception\TransportException;
use Tests\TestCase;

class PasswordRecoveryTest extends TestCase
{
    use LazilyRefreshDatabase;

    public function test_link_requests_hide_account_existence_and_broker_throttling(): void
    {
        Notification::fake();
        $user = User::factory()->create();
        $known = $this->postJson('/api/v1/forgot-password', ['email' => $user->email])->assertAccepted()->json();
        $unknown = $this->postJson('/api/v1/forgot-password', ['email' => 'unknown@example.test'])->assertAccepted()->json();
        $again = $this->postJson('/api/v1/forgot-password', ['email' => $user->email])->assertAccepted()->json();
        $this->assertSame($known, $unknown);
        $this->assertSame($known, $again);
        Notification::assertSentToTimes($user, ResetCustomerPassword::class, 1);
        $this->assertDatabaseCount('password_reset_tokens', 1);
    }

    public function test_link_request_and_reset_share_an_ip_rate_limit_with_an_indonesian_message(): void
    {
        foreach (range(1, 5) as $attempt) {
            $this->postJson('/api/v1/forgot-password', ['email' => 'unknown'.$attempt.'@example.test'])->assertAccepted();
        }
        $this->postJson('/api/v1/reset-password', [])->assertTooManyRequests()
            ->assertJsonPath('code', 'rate_limit_exceeded')->assertHeader('Retry-After');
    }

    public function test_valid_reset_changes_the_password_consumes_the_token_and_revokes_sessions(): void
    {
        Notification::fake();
        $user = User::factory()->create();
        $oldEmail = $user->email;
        $first = $user->createToken('first');
        $user->createToken('second');
        DB::table('sessions')->insert(['id' => 'password-session', 'user_id' => $user->id, 'payload' => 'opaque', 'last_activity' => now()->timestamp]);
        $this->postJson('/api/v1/forgot-password', ['email' => $oldEmail])->assertAccepted();
        $token = Notification::sent($user, ResetCustomerPassword::class)->first()->token;
        $stored = DB::table('password_reset_tokens')->where('email', $oldEmail)->value('token');
        $this->assertNotSame($token, $stored);
        $this->assertTrue(Hash::check($token, $stored));
        $payload = ['email' => $oldEmail, 'token' => $token, 'password' => 'KataSandiBaru123!', 'password_confirmation' => 'KataSandiBaru123!'];
        $this->postJson('/api/v1/reset-password', $payload)->assertOk();
        $this->assertTrue(Hash::check('KataSandiBaru123!', $user->fresh()->password));
        $this->assertNotSame($user->remember_token, $user->fresh()->remember_token);
        $this->assertDatabaseCount('personal_access_tokens', 0);
        $this->assertDatabaseMissing('sessions', ['user_id' => $user->id]);
        $this->assertDatabaseMissing('password_reset_tokens', ['email' => $oldEmail]);
        $this->postJson('/api/v1/reset-password', $payload)->assertUnprocessable()->assertJsonPath('code', 'invalid_reset_token');
        auth()->forgetGuards();
        $this->withToken($first->plainTextToken)->getJson('/api/v1/user')->assertUnauthorized();
        $this->postJson('/api/v1/login', ['email' => $oldEmail, 'password' => 'KataSandiBaru123!'])->assertOk();
    }

    public function test_invalid_expired_and_unknown_reset_tokens_have_the_same_response(): void
    {
        $this->freezeTime();
        $user = User::factory()->create();
        $token = Password::createToken($user);
        $user->createToken('keep');
        $payload = ['email' => $user->email, 'token' => 'wrong', 'password' => 'KataSandiBaru123!', 'password_confirmation' => 'KataSandiBaru123!'];
        $invalid = $this->postJson('/api/v1/reset-password', $payload)->assertUnprocessable()->json();
        $unknown = $this->postJson('/api/v1/reset-password', [...$payload, 'email' => 'unknown@example.test'])->assertUnprocessable()->json();
        $this->travel(61)->minutes();
        $expired = $this->postJson('/api/v1/reset-password', [...$payload, 'token' => $token])->assertUnprocessable()->json();
        $this->assertSame($invalid, $unknown);
        $this->assertSame($invalid, $expired);
        $this->assertTrue(Hash::check('password', $user->fresh()->password));
        $this->assertDatabaseCount('personal_access_tokens', 1);
        $this->travelBack();
    }

    public function test_validation_does_not_change_password_or_tokens(): void
    {
        $user = User::factory()->create();
        $token = Password::createToken($user);
        $this->postJson('/api/v1/forgot-password', ['email' => 'invalid'])->assertUnprocessable()->assertJsonValidationErrors('email');
        $this->postJson('/api/v1/reset-password', ['email' => $user->email, 'token' => $token, 'password' => 'short', 'password_confirmation' => 'different'])
            ->assertUnprocessable()->assertJsonValidationErrors('password');
        $this->assertTrue(Password::tokenExists($user, $token));
        $this->assertTrue(Hash::check('password', $user->fresh()->password));
    }

    public function test_registration_cannot_inherit_an_abandoned_reset_token_for_the_same_email(): void
    {
        $email = 'reused@example.test';
        $oldToken = 'old-reset-token';
        DB::table('password_reset_tokens')->insert(['email' => $email, 'token' => Hash::make($oldToken), 'created_at' => now()]);
        $this->postJson('/api/v1/register', ['name' => 'Pelanggan baru', 'email' => $email,
            'password' => 'KataSandiBaru123!', 'password_confirmation' => 'KataSandiBaru123!'])->assertCreated();
        $this->assertDatabaseMissing('password_reset_tokens', ['email' => $email]);
        $this->postJson('/api/v1/reset-password', ['email' => $email, 'token' => $oldToken,
            'password' => 'PengambilAlih123!', 'password_confirmation' => 'PengambilAlih123!'])->assertUnprocessable();
        $this->assertTrue(Hash::check('KataSandiBaru123!', User::query()->where('email', $email)->firstOrFail()->password));
    }

    public function test_anonymized_accounts_cannot_receive_reset_links_or_be_reactivated(): void
    {
        Notification::fake();
        $user = User::factory()->create(['anonymized_at' => now()]);
        $token = Password::createToken($user);
        $this->postJson('/api/v1/forgot-password', ['email' => $user->email])->assertAccepted();
        Notification::assertNothingSent();
        $this->postJson('/api/v1/reset-password', ['email' => $user->email, 'token' => $token,
            'password' => 'KataSandiBaru123!', 'password_confirmation' => 'KataSandiBaru123!'])->assertUnprocessable()->assertJsonPath('code', 'invalid_reset_token');
        $this->postJson('/api/v1/login', ['email' => $user->email, 'password' => 'password'])->assertUnprocessable();
    }

    public function test_email_is_indonesian_and_uses_the_configured_origin_not_the_request_host(): void
    {
        Notification::fake();
        config(['app.url' => 'https://campnesia.example.test']);
        $user = User::factory()->create();
        $this->withServerVariables(['HTTP_HOST' => 'untrusted.example.test'])
            ->postJson('/api/v1/forgot-password', ['email' => $user->email])->assertAccepted();
        $notification = Notification::sent($user, ResetCustomerPassword::class)->first();
        $mail = $notification->toMail($user);
        $this->assertSame('Atur ulang kata sandi CAMPNESIA', $mail->subject);
        $this->assertStringStartsWith('https://campnesia.example.test/reset-password/', $mail->viewData['resetUrl']);
        $html = $mail->render();
        $this->assertStringContainsString('Tautan ini berlaku selama 60 menit', $html);
        $this->assertStringNotContainsString('If you', $html);
    }

    public function test_mail_transport_failure_does_not_disclose_account_existence(): void
    {
        $user = User::factory()->create();
        Notification::shouldReceive('send')->once()->andThrow(new TransportException('Gangguan pengiriman pengujian.'));
        $known = $this->postJson('/api/v1/forgot-password', ['email' => $user->email])->assertAccepted()->json();
        $unknown = $this->postJson('/api/v1/forgot-password', ['email' => 'unknown@example.test'])->assertAccepted()->json();
        $this->assertSame($known, $unknown);
    }

    public function test_email_link_opens_a_working_reset_form_without_changing_the_password_on_get(): void
    {
        $user = User::factory()->create();
        $token = Password::createToken($user);
        $url = route('password.reset', ['token' => $token, 'email' => $user->email]);
        $this->get($url)->assertOk()->assertSee('Simpan kata sandi')->assertSee('autocomplete="new-password"', escape: false)
            ->assertHeader('Referrer-Policy', 'no-referrer');
        $this->assertTrue(Hash::check('password', $user->fresh()->password));
        $this->from($url)->post(route('password.update'), ['email' => $user->email, 'token' => $token,
            'password' => 'KataSandiBaru123!', 'password_confirmation' => 'KataSandiBaru123!'])->assertOk()->assertSee('Kata sandi berhasil diubah.');
        $this->assertTrue(Hash::check('KataSandiBaru123!', $user->fresh()->password));
    }
}

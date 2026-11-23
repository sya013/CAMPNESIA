<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\LazilyRefreshDatabase;
use Illuminate\Support\Facades\Validator;
use Tests\TestCase;

class EmailTerminologyTest extends TestCase
{
    use LazilyRefreshDatabase;

    public function test_indonesian_admin_and_form_labels_use_email(): void
    {
        app()->setLocale('id');
        $attributes = __('validation.attributes');
        $this->assertSame('Email', __('admin.email'));
        $this->assertSame('Email', $attributes['email']);
        $this->assertSame('Email', $attributes['form.email']);
    }

    public function test_indonesian_email_validation_uses_email_for_flat_and_nested_fields(): void
    {
        app()->setLocale('id');
        $validator = Validator::make(['email' => 'invalid', 'form' => ['email' => 'invalid']],
            ['email' => ['email'], 'form.email' => ['email']]);
        $this->assertTrue($validator->fails());
        $this->assertSame('Email harus berupa alamat email yang valid.', $validator->errors()->first('email'));
        $this->assertSame('Email harus berupa alamat email yang valid.', $validator->errors()->first('form.email'));
    }

    public function test_customer_registration_returns_the_indonesian_email_validation_message(): void
    {
        app()->setLocale('id');
        $this->postJson('/api/v1/register', ['name' => 'Pelanggan pengujian', 'email' => 'invalid',
            'password' => 'PasswordUji123!', 'password_confirmation' => 'PasswordUji123!'])
            ->assertUnprocessable()->assertJsonValidationErrors('email')
            ->assertJsonPath('errors.email.0', 'Email harus berupa alamat email yang valid.');
        $this->assertDatabaseCount('users', 0);
    }
}

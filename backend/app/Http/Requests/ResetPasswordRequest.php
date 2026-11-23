<?php

namespace App\Http\Requests;

class ResetPasswordRequest extends ForgotPasswordRequest
{
    public function rules(): array
    {
        return [...parent::rules(), 'token' => ['required', 'string', 'max:255'],
            'password' => ['required', 'string', 'min:8', 'max:128', 'confirmed']];
    }

    public function messages(): array
    {
        return [...parent::messages(), 'token.required' => 'Tautan pengaturan ulang tidak valid.',
            'token.string' => 'Tautan pengaturan ulang tidak valid.', 'token.max' => 'Tautan pengaturan ulang tidak valid.',
            'password.required' => 'Masukkan kata sandi baru.', 'password.string' => 'Kata sandi tidak valid.',
            'password.min' => 'Kata sandi minimal 8 karakter.', 'password.max' => 'Kata sandi maksimal 128 karakter.',
            'password.confirmed' => 'Konfirmasi kata sandi tidak cocok.'];
    }
}

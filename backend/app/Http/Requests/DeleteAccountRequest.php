<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class DeleteAccountRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return ['password' => ['required', 'string', 'max:128']];
    }

    public function messages(): array
    {
        return ['password.required' => 'Masukkan kata sandi untuk menghapus akun.',
            'password.string' => 'Kata sandi tidak valid.', 'password.max' => 'Kata sandi maksimal 128 karakter.'];
    }
}

<?php

namespace App\Console\Commands;

use App\Models\User;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\Validator;

class CreateCampnesiaAdmin extends Command
{
    protected $signature = 'campnesia:admin {email} {--name=Admin Campnesia}';

    protected $description = 'Membuat admin CAMPNESIA tanpa mengubah akun yang sudah ada';

    public function handle(): int
    {
        $email = $this->argument('email');
        $validator = Validator::make(['email' => $email], ['email' => 'required|email|max:255|unique:users,email']);
        if ($validator->fails()) {
            $this->error($validator->errors()->first());

            return self::FAILURE;
        }
        $password = $this->secret('Kata sandi admin (minimal 12 karakter)');
        if (! is_string($password) || strlen($password) < 12) {
            $this->error('Minimal 12 karakter.');

            return self::FAILURE;
        }
        $user = new User(['name' => $this->option('name'), 'email' => $email, 'password' => $password]);
        $user->role = 'admin';
        $user->save();
        $this->info('Akun admin berhasil dibuat.');

        return self::SUCCESS;
    }
}

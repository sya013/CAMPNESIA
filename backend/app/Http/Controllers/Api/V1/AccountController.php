<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\DeleteAccountRequest;
use App\Models\Order;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;

class AccountController extends Controller
{
    public function destroy(DeleteAccountRequest $request): JsonResponse
    {
        return DB::transaction(function () use ($request): JsonResponse {
            $user = User::query()->lockForUpdate()->findOrFail($request->user()->id);
            if ($user->role !== 'customer') {
                return response()->json(['code' => 'account_deletion_forbidden', 'message' => 'Akun admin atau staf tidak dapat dihapus melalui aplikasi.'], 403);
            }
            abort_if($user->anonymized_at !== null, 401, 'Sesi berakhir, silakan masuk lagi.');
            if (! Hash::check($request->validated('password'), $user->password)) {
                return response()->json(['code' => 'invalid_password', 'message' => 'Kata sandi salah.', 'errors' => ['password' => ['Kata sandi salah.']]], 422);
            }
            if ($user->orders()->whereIn('status', Order::RESERVING_STATUSES)->exists()) {
                return response()->json(['code' => 'account_has_active_orders', 'message' => 'Akun belum dapat dihapus karena masih memiliki pesanan yang berlangsung. Selesaikan atau batalkan pesanan terlebih dahulu.'], 409);
            }
            DB::table(config('auth.passwords.users.table'))->where('email', $user->email)->delete();
            $user->forceFill(['name' => 'Akun dihapus', 'email' => 'anon-'.Str::uuid().'@deleted.invalid',
                'phone' => null, 'address' => null, 'email_verified_at' => null,
                'password' => Str::random(64), 'remember_token' => Str::random(60), 'anonymized_at' => now()])->save();
            $user->tokens()->delete();
            DB::table('sessions')->where('user_id', $user->id)->delete();

            return response()->json(['message' => 'Akun berhasil dihapus. Riwayat pesanan tetap disimpan dengan identitas anonim.']);
        }, attempts: 3);
    }
}

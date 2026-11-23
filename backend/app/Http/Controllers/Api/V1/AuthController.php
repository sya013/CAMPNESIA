<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\LoginRequest;
use App\Http\Requests\RegisterRequest;
use App\Http\Resources\UserResource;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\ValidationException;

class AuthController extends Controller
{
    public function register(RegisterRequest $request): JsonResponse
    {
        return DB::transaction(function () use ($request): JsonResponse {
            $user = User::query()->create($request->safe()->only(['name', 'email', 'password', 'phone', 'address']));
            $user->refresh();
            DB::table(config('auth.passwords.users.table'))->where('email', $user->email)->delete();

            return response()->json(['data' => ['user' => new UserResource($user), 'token' => $user->createToken('flutter')->plainTextToken, 'token_type' => 'Bearer']], 201);
        });
    }

    public function login(LoginRequest $request): JsonResponse
    {
        return DB::transaction(function () use ($request): JsonResponse {
            $user = User::query()->where('email', $request->validated('email'))->whereNull('anonymized_at')->lockForUpdate()->first();
            if (! $user || ! Hash::check($request->validated('password'), $user->password)) {
                throw ValidationException::withMessages(['email' => 'Email atau kata sandi salah.']);
            }

            return response()->json(['data' => ['user' => new UserResource($user), 'token' => $user->createToken($request->validated('device_name') ?? 'flutter')->plainTextToken, 'token_type' => 'Bearer']]);
        }, attempts: 3);
    }

    public function logout(Request $request): JsonResponse
    {
        $request->user()->currentAccessToken()?->delete();

        return response()->json(['message' => 'Berhasil keluar.']);
    }
}

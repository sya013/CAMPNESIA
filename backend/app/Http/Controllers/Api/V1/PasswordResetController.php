<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\ForgotPasswordRequest;
use App\Http\Requests\ResetPasswordRequest;
use App\Models\User;
use App\Notifications\ResetCustomerPassword;
use Illuminate\Auth\Events\PasswordReset;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Password;
use Illuminate\Support\Str;
use Symfony\Component\Mailer\Exception\TransportExceptionInterface;

class PasswordResetController extends Controller
{
    public function store(ForgotPasswordRequest $request): JsonResponse
    {
        try {
            DB::transaction(function () use ($request): void {
                User::query()->where('email', $request->validated('email'))->whereNull('anonymized_at')->lockForUpdate()->first();
                Password::sendResetLink(['email' => $request->validated('email'), 'anonymized_at' => null],
                    function (User $user, string $token): void {
                        $user->notify(new ResetCustomerPassword($token));
                    });
            }, attempts: 3);
        } catch (TransportExceptionInterface $exception) {
            report($exception);
        }

        return response()->json(['message' => 'Jika email terdaftar, tautan untuk mengatur ulang kata sandi akan dikirim.'], 202);
    }

    public function form(Request $request, string $token): Response
    {
        $email = $request->query('email');

        return response()->view('auth.reset-password', ['token' => $token, 'email' => is_string($email) ? $email : ''])
            ->header('Cache-Control', 'no-store')->header('Referrer-Policy', 'no-referrer');
    }

    public function reset(ResetPasswordRequest $request): JsonResponse|Response
    {
        $status = DB::transaction(function () use ($request): string {
            $user = User::query()->where('email', $request->validated('email'))->whereNull('anonymized_at')->lockForUpdate()->first();
            if (! $user) {
                return Password::InvalidToken;
            }

            return Password::reset([...$request->validated(), 'anonymized_at' => null],
                function (User $user, string $password): void {
                    $user->forceFill(['password' => $password, 'remember_token' => Str::random(60)])->save();
                    $user->tokens()->delete();
                    DB::table('sessions')->where('user_id', $user->id)->delete();
                    event(new PasswordReset($user));
                });
        }, attempts: 3);
        $success = $status === Password::PasswordReset;
        $message = $success ? 'Kata sandi berhasil diubah. Silakan masuk lagi.' : 'Tautan pengaturan ulang tidak valid atau sudah kedaluwarsa. Minta tautan baru.';
        if ($request->is('api/*') || $request->expectsJson()) {
            return response()->json($success ? ['message' => $message] : ['code' => 'invalid_reset_token', 'message' => $message], $success ? 200 : 422);
        }

        return response()->view('auth.reset-password', ['token' => $request->validated('token'), 'email' => $request->validated('email'),
            'success' => $success, 'message' => $message], $success ? 200 : 422)
            ->header('Cache-Control', 'no-store')->header('Referrer-Policy', 'no-referrer');
    }
}

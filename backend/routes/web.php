<?php

use App\Http\Controllers\Api\V1\PasswordResetController;
use App\Http\Controllers\Api\V1\PaymentController;
use Illuminate\Support\Facades\Route;

Route::get('reset-password/{token}', [PasswordResetController::class, 'form'])->name('password.reset')->middleware('throttle:30,1');
Route::post('reset-password', [PasswordResetController::class, 'reset'])->name('password.update')->middleware('throttle:password-recovery');

Route::get('admin/payment-proofs/{payment}', [PaymentController::class, 'proof'])->middleware('auth')->name('payment.proof');

Route::get('/', function () {
    return view('welcome');
});

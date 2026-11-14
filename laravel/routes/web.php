<?php

use App\Http\Controllers\Api\V1\PaymentController;
use Illuminate\Support\Facades\Route;

Route::get('admin/payment-proofs/{payment}', [PaymentController::class, 'proof'])->middleware('auth')->name('payment.proof');

Route::get('/', function () {
    return view('welcome');
});

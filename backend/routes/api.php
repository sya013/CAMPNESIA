<?php

use App\Http\Controllers\Api\V1\HeroBannerController;
use App\Http\Controllers\Api\V1\AccountController;
use App\Http\Controllers\Api\V1\AuthController;
use App\Http\Controllers\Api\V1\CategoryController;
use App\Http\Controllers\Api\V1\NotificationController;
use App\Http\Controllers\Api\V1\OrderController;
use App\Http\Controllers\Api\V1\PasswordResetController;
use App\Http\Controllers\Api\V1\PaymentController;
use App\Http\Controllers\Api\V1\PickupInfoController;
use App\Http\Controllers\Api\V1\ProductAvailabilityController;
use App\Http\Controllers\Api\V1\ProductController;
use App\Http\Controllers\Api\V1\ProfileController;
use App\Http\Controllers\Api\V1\RentalPackageController;
use Illuminate\Support\Facades\Route;

Route::prefix('v1')->group(function (): void {
    Route::post('register', [AuthController::class, 'register'])->middleware('throttle:5,1');
    Route::post('login', [AuthController::class, 'login'])->middleware('throttle:5,1');
    Route::post('forgot-password', [PasswordResetController::class, 'store'])->middleware('throttle:password-recovery');
    Route::post('reset-password', [PasswordResetController::class, 'reset'])->middleware('throttle:password-recovery');
    Route::get('categories', [CategoryController::class, 'index']);
    Route::get('products', [ProductController::class, 'index']);
    Route::get('hero-banners', [HeroBannerController::class, 'index']);
    Route::get('products/{product}', [ProductController::class, 'show'])->whereNumber('product');
    Route::get('products/{product}/availability', [ProductAvailabilityController::class, 'show'])->whereNumber('product');
    Route::get('products/{product}/unavailable-dates', [ProductAvailabilityController::class, 'unavailableDates'])->whereNumber('product');
    Route::get('pickup-info', PickupInfoController::class);

    // Rental Packages
    Route::get('rental-packages', [RentalPackageController::class, 'index']);
    Route::get('rental-packages/{package}', [RentalPackageController::class, 'show'])->whereNumber('package');
    Route::get('rental-packages/{package}/availability', [RentalPackageController::class, 'availability'])->whereNumber('package');

    Route::middleware(['auth:sanctum', 'throttle:60,1'])->group(function (): void {
        Route::get('notifications', [NotificationController::class, 'index']);
        Route::get('notifications/unread-count', [NotificationController::class, 'unreadCount']);
        Route::patch('notifications/read-all', [NotificationController::class, 'markAllAsRead']);
        Route::patch('notifications/{id}/read', [NotificationController::class, 'markAsRead'])->whereUuid('id');
        Route::post('logout', [AuthController::class, 'logout']);
        Route::delete('account', [AccountController::class, 'destroy'])->middleware('throttle:5,1');
        Route::get('user', [ProfileController::class, 'show']);
        Route::put('profile', [ProfileController::class, 'update']);
        Route::get('orders', [OrderController::class, 'index']);
        Route::post('orders', [OrderController::class, 'store']);
        Route::post('orders/{order}/payments', [PaymentController::class, 'store'])->whereNumber('order')->middleware('throttle:10,1');
        Route::get('orders/{order}', [OrderController::class, 'show'])->whereNumber('order');
    });
});
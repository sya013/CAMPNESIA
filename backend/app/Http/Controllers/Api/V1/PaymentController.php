<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\StorePaymentRequest;
use App\Http\Resources\OrderResource;
use App\Models\Payment;
use App\Services\PaymentService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Symfony\Component\HttpFoundation\StreamedResponse;

class PaymentController extends Controller
{
    public function store(StorePaymentRequest $request, int $order, PaymentService $service): OrderResource
    {
        $owned = $request->user()->orders()->findOrFail($order);
        $service->submit($owned, $request->validated(), $request->file('proof'));

        return new OrderResource($owned->fresh()->load('items', 'payments'));
    }

    public function proof(Request $request, Payment $payment): StreamedResponse
    {
        abort_unless($request->user()?->role === 'admin', 403);

        return Storage::disk('local')->response($payment->proof_path, headers: ['Cache-Control' => 'private, no-store', 'X-Content-Type-Options' => 'nosniff']);
    }
}

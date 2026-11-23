<?php

namespace App\Http\Resources;

use App\Services\PaymentService;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class OrderResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $paid = $this->resource->paidAmount();
        $waiting = $this->payments->contains('status', 'pending');
        $expired = $this->resource->paymentExpired();
        $payments = $this->payments->sortBy('id')->values();

        return ['id' => $this->id, 'order_number' => $this->order_number, 'user_id' => $this->user_id, 'start_date' => $this->start_date->toDateString(), 'end_date' => $this->end_date->toDateString(), 'total_price' => $this->total_price, 'status' => $this->status, 'notes' => $this->notes, 'created_at' => $this->created_at?->toIso8601String(), 'items' => OrderItemResource::collection($this->whenLoaded('items')),
            'paid_amount' => $paid, 'remaining_amount' => max(0, $this->total_price - $paid), 'minimum_payment' => $paid === 0 ? intdiv($this->total_price + 1, 2) : max(0, $this->total_price - $paid),
            'payment_due_at' => $this->payment_due_at?->toIso8601String(), 'payment_expired' => $expired,
            'payment_option' => $this->payment_option, 'cancellation_reason' => $this->cancellation_reason,
            'can_pay' => in_array($this->status, ['pending', 'confirmed'], true) && ! $expired && ! $waiting && $paid < $this->total_price,
            'payment_status' => $paid >= $this->total_price ? 'paid' : ($waiting ? 'review' : ($expired ? 'expired' : ($paid > 0 ? 'partial' : 'unpaid'))),
            'bank' => app(PaymentService::class)->bank(), 'payments' => PaymentResource::collection($payments)];
    }
}

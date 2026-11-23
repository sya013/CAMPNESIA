<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class PaymentResource extends JsonResource
{
    /**
     * Transform the resource into an array.
     *
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return ['id' => $this->id, 'amount' => $this->amount, 'status' => $this->status, 'is_demo' => $this->is_demo,
            'bank_name' => $this->bank_name, 'account_number' => $this->bank_account, 'account_holder' => $this->bank_holder,
            'review_note' => $this->review_note, 'created_at' => $this->created_at->toIso8601String(), 'reviewed_at' => $this->reviewed_at?->toIso8601String()];
    }
}

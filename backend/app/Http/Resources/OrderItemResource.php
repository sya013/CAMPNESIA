<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class OrderItemResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return ['id' => $this->id, 'product_id' => $this->product_id, 'product_name' => $this->product_name, 'category_name' => $this->category_name, 'quantity' => $this->quantity, 'price' => $this->price, 'rental_days' => $this->rental_days, 'subtotal' => $this->subtotal];
    }
}

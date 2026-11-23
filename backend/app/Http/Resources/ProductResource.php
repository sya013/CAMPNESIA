<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Support\Facades\Storage;

class ProductResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return ['id' => $this->id, 'category_id' => $this->category_id, 'name' => $this->name, 'slug' => $this->slug, 'description' => $this->description, 'price_per_day' => $this->price_per_day, 'stock' => $this->stock, 'image' => $this->image, 'image_url' => $this->image ? Storage::disk('public')->url($this->image) : null, 'is_active' => $this->is_active, 'recommended_for' => $this->recommended_for ?? [], 'category' => new CategoryResource($this->whenLoaded('category'))];
    }
}

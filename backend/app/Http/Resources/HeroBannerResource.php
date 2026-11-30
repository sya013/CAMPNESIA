<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class HeroBannerResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'category' => $this->category,
            'title' => $this->title,
            'description' => $this->description,
            'image_asset' => $this->image_asset,
            'image_url' => $this->image_url,
            'button_text' => $this->button_text,
            'action' => $this->action,
            'sort_order' => $this->sort_order,
            'is_active' => $this->is_active,
        ];
    }
}
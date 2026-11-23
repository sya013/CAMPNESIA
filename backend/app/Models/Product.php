<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Product extends Model
{
    use HasFactory;

    public const RECOMMENDATION_DESTINATIONS = ['gunung' => 'Gunung', 'pantai' => 'Pantai', 'piknik' => 'Piknik'];

    protected $fillable = ['category_id', 'name', 'slug', 'description', 'price_per_day', 'stock', 'image', 'is_active', 'recommended_for'];

    protected function casts(): array
    {
        return ['is_active' => 'boolean', 'price_per_day' => 'integer', 'stock' => 'integer', 'recommended_for' => 'array'];
    }

    public function category(): BelongsTo
    {
        return $this->belongsTo(Category::class);
    }

    public function orderItems(): HasMany
    {
        return $this->hasMany(OrderItem::class);
    }
}

<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class HeroBanner extends Model
{
    public const ACTIONS = [
        'recommendations',
        'destinations',
        'catalog',
    ];

    protected $fillable = [
        'category',
        'title',
        'description',
        'image_asset',
        'image_url',
        'button_text',
        'action',
        'sort_order',
        'is_active',
    ];

    protected function casts(): array
    {
        return [
            'sort_order' => 'integer',
            'is_active' => 'boolean',
        ];
    }
}
<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\HeroBannerResource;
use App\Models\HeroBanner;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class HeroBannerController extends Controller
{
    public function index(): AnonymousResourceCollection
    {
        $banners = HeroBanner::query()
            ->where('is_active', true)
            ->whereIn('action', HeroBanner::ACTIONS)
            ->orderBy('sort_order')
            ->orderBy('id')
            ->get();

        return HeroBannerResource::collection($banners);
    }
}
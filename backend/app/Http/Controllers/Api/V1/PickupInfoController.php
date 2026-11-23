<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\BusinessSetting;
use Illuminate\Http\JsonResponse;

class PickupInfoController extends Controller
{
    public function __invoke(): JsonResponse
    {
        $settings = BusinessSetting::query()->find(1);

        return response()->json(['data' => [
            'pickup_address' => $settings?->pickup_address,
            'operating_hours' => $settings?->operating_hours,
            'pickup_notes' => $settings?->pickup_notes,
            'admin_contact' => $settings?->admin_contact,
        ]]);
    }
}

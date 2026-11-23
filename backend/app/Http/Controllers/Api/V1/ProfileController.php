<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\UpdateProfileRequest;
use App\Http\Resources\UserResource;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class ProfileController extends Controller
{
    public function show(Request $request): UserResource
    {
        return new UserResource($request->user());
    }

    public function update(UpdateProfileRequest $request): UserResource
    {
        return DB::transaction(function () use ($request): UserResource {
            $user = User::query()->lockForUpdate()->findOrFail($request->user()->id);
            abort_if($user->anonymized_at !== null, 401, 'Sesi berakhir, silakan masuk lagi.');
            $user->update($request->validated());

            return new UserResource($user->fresh());
        }, attempts: 3);
    }
}

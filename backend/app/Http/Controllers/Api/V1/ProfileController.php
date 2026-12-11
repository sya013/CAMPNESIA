<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\UpdateProfileRequest;
use App\Http\Resources\UserResource;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Throwable;

class ProfileController extends Controller
{
    public function show(Request $request): UserResource
    {
        return new UserResource($request->user());
    }

    public function update(UpdateProfileRequest $request): UserResource
    {
        $avatarPath = $request->hasFile('avatar')
            ? $request->file('avatar')->store('avatars', 'public')
            : null;
        abort_if($avatarPath === false, 500, 'Foto profil belum dapat disimpan.');
        $oldAvatarPath = null;
        try {
            $resource = DB::transaction(function () use ($request, $avatarPath, &$oldAvatarPath): UserResource {
                $user = User::query()->lockForUpdate()->findOrFail($request->user()->id);
                abort_if($user->anonymized_at !== null, 401, 'Sesi berakhir, silakan masuk lagi.');
                $user->fill($request->safe()->except('avatar'));
                if ($avatarPath !== null) {
                    $oldAvatarPath = $user->avatar_path;
                    $user->forceFill(['avatar_path' => $avatarPath]);
                }
                $user->save();

                return new UserResource($user->fresh());
            }, attempts: 3);
        } catch (Throwable $error) {
            if ($avatarPath !== null) {
                Storage::disk('public')->delete($avatarPath);
            }
            throw $error;
        }
        if ($oldAvatarPath !== null) {
            Storage::disk('public')->delete($oldAvatarPath);
        }

        return $resource;
    }
}

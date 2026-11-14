<?php

namespace App\Filament\Resources\Orders\Pages;

use App\Filament\Resources\Orders\OrderResource;
use App\Models\Order;
use App\Models\User;
use App\Services\OrderService;
use Filament\Actions\CreateAction;
use Filament\Resources\Pages\ManageRecords;
use Illuminate\Support\Facades\Gate;
use Illuminate\Validation\ValidationException;

class ManageOrders extends ManageRecords
{
    protected static string $resource = OrderResource::class;

    protected function getHeaderActions(): array
    {
        return [CreateAction::make()->using(function (array $data): Order {
            Gate::authorize('create', Order::class);

            try {
                return app(OrderService::class)->create(User::query()->findOrFail($data['user_id']), $data);
            } catch (ValidationException $exception) {
                $path = $this->getSchema($this->getMountedActionSchemaName())->getStatePath();
                $errors = [];
                foreach ($exception->errors() as $field => $messages) {
                    $errors[$path.'.'.$field] = $messages;
                }
                throw ValidationException::withMessages($errors);
            }
        })];
    }
}

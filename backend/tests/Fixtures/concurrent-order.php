<?php

use App\Models\User;
use App\Services\OrderService;
use Illuminate\Contracts\Console\Kernel;
use Illuminate\Validation\ValidationException;

require dirname(__DIR__, 2).'/vendor/autoload.php';
$app = require dirname(__DIR__, 2).'/bootstrap/app.php';
$app->make(Kernel::class)->bootstrap();
if (config('database.default') !== 'mysql' || config('database.connections.mysql.database') !== 'campnesia_testing') {
    throw new RuntimeException('Worker concurrency hanya untuk campnesia_testing.');
}
$productId = (int) $argv[1];
$userId = (int) $argv[2];
$targetTime = (float) $argv[3];
while (microtime(true) < $targetTime) {
    usleep(10000);
}
try {
    $data = [
        'start_date' => today()->toDateString(), 'end_date' => today()->toDateString(),
        'items' => [['product_id' => $productId, 'quantity' => 1]],
    ];
    if (isset($argv[4])) {
        $data['request_key'] = $argv[4];
    }
    $order = app(OrderService::class)->create(User::query()->findOrFail($userId), $data);
    echo isset($argv[4]) ? 'order:'.$order->id : 'created';
} catch (ValidationException $exception) {
    echo 'stock_rejected';
}

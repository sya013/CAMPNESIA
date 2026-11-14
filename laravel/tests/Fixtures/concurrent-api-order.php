<?php

use Illuminate\Contracts\Http\Kernel;
use Illuminate\Http\Request;

require dirname(__DIR__, 2).'/vendor/autoload.php';
$app = require dirname(__DIR__, 2).'/bootstrap/app.php';
$app->make(Illuminate\Contracts\Console\Kernel::class)->bootstrap();
$kernel = $app->make(Kernel::class);
if (config('database.default') !== 'mysql' || config('database.connections.mysql.database') !== 'campnesia_testing') {
    throw new RuntimeException('Worker konkurensi hanya untuk campnesia_testing.');
}
while (microtime(true) < (float) $argv[3]) {
    usleep(10000);
}
$request = Request::create('/api/v1/orders', 'POST', server: [
    'CONTENT_TYPE' => 'application/json', 'HTTP_ACCEPT' => 'application/json',
    'HTTP_AUTHORIZATION' => 'Bearer '.$argv[2], 'HTTP_IDEMPOTENCY_KEY' => $argv[4],
], content: json_encode([
    'start_date' => today()->toDateString(), 'end_date' => today()->toDateString(), 'payment_option' => 'full',
    'items' => [['product_id' => (int) $argv[1], 'quantity' => 1]],
], JSON_THROW_ON_ERROR));
$response = $kernel->handle($request);
echo json_encode(['status' => $response->getStatusCode(), 'body' => json_decode($response->getContent(), true, flags: JSON_THROW_ON_ERROR)], JSON_THROW_ON_ERROR);
$kernel->terminate($request, $response);

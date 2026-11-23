<?php

namespace Tests\Feature;

use App\Models\Order;
use App\Models\Product;
use App\Models\User;
use Illuminate\Foundation\Testing\DatabaseMigrations;
use PHPUnit\Framework\Attributes\DataProvider;
use Symfony\Component\Process\Process;
use Tests\TestCase;

class ConcurrentApiOrderTest extends TestCase
{
    use DatabaseMigrations;

    public static function submissions(): array
    {
        return ['different customers' => [false], 'same customer retry' => [true]];
    }

    #[DataProvider('submissions')]
    public function test_concurrent_api_submissions_reserve_the_last_unit_once(bool $retry): void
    {
        $product = Product::factory()->create(['stock' => 1]);
        $firstUser = User::factory()->create();
        $secondUser = $retry ? $firstUser : User::factory()->create();
        $environment = ['APP_ENV' => 'testing', 'DB_CONNECTION' => 'mysql', 'DB_DATABASE' => 'campnesia_testing',
            'DB_HOST' => '127.0.0.1', 'DB_PORT' => '3306', 'DB_USERNAME' => 'root', 'DB_PASSWORD' => '', 'DB_URL' => '', 'CACHE_STORE' => 'array'];
        $start = (string) (microtime(true) + 2);
        $processes = [];
        foreach ([$firstUser, $secondUser] as $index => $user) {
            $processes[] = new Process([PHP_BINARY, base_path('tests/Fixtures/concurrent-api-order.php'),
                (string) $product->id, $user->createToken('concurrency-test')->plainTextToken, $start,
                str_repeat($retry || $index === 0 ? 'a' : 'b', 32),
            ], base_path(), $environment, timeout: 30);
        }
        foreach ($processes as $process) {
            $process->start();
        }
        $results = [];
        foreach ($processes as $process) {
            $process->wait();
            $this->assertSame(0, $process->getExitCode(), $process->getErrorOutput());
            $this->assertJson($process->getOutput(), $process->getOutput());
            $results[] = json_decode($process->getOutput(), true, flags: JSON_THROW_ON_ERROR);
        }
        $statuses = array_column($results, 'status');
        sort($statuses);
        $this->assertSame($retry ? [201, 201] : [201, 422], $statuses);
        if ($retry) {
            $this->assertSame($results[0]['body']['data']['id'], $results[1]['body']['data']['id']);
        } else {
            $rejected = collect($results)->firstWhere('status', 422);
            $this->assertSame('stock_unavailable', $rejected['body']['code']);
            $this->assertSame(0, $rejected['body']['data']['available_quantity']);
        }
        $this->assertDatabaseCount('orders', 1);
        $this->assertDatabaseCount('order_items', 1);
        $this->assertSame(1, Order::query()->firstOrFail()->items->sum('quantity'));
    }
}

<?php

namespace Tests\Integration;

use App\Models\Product;
use App\Models\User;
use Illuminate\Foundation\Testing\DatabaseMigrations;
use Symfony\Component\Process\Process;
use Tests\TestCase;

class ConcurrentOrderTest extends TestCase
{
    use DatabaseMigrations;

    public function test_two_concurrent_retries_with_the_same_key_return_one_order(): void
    {
        $user = User::factory()->create();
        $product = Product::factory()->create(['stock' => 1]);
        $env = ['APP_ENV' => 'testing', 'DB_CONNECTION' => 'mysql', 'DB_DATABASE' => 'campnesia_testing', 'DB_HOST' => '127.0.0.1', 'DB_PORT' => '3306', 'DB_USERNAME' => 'root', 'DB_PASSWORD' => '', 'DB_URL' => '', 'CACHE_STORE' => 'array'];
        $args = [PHP_BINARY, base_path('tests/Fixtures/concurrent-order.php'), (string) $product->id, (string) $user->id, (string) (microtime(true) + 3), str_repeat('b', 32)];
        $first = new Process($args, base_path(), $env, timeout: 60);
        $second = new Process($args, base_path(), $env, timeout: 60);
        $first->start();
        $second->start();
        $first->wait();
        $second->wait();
        $this->assertSame(0, $first->getExitCode(), $first->getErrorOutput());
        $this->assertSame(0, $second->getExitCode(), $second->getErrorOutput());
        $this->assertStringStartsWith('order:', trim($first->getOutput()));
        $this->assertSame(trim($first->getOutput()), trim($second->getOutput()));
        $this->assertDatabaseCount('orders', 1);
        $this->assertDatabaseCount('order_items', 1);
    }

    public function test_two_concurrent_requests_cannot_reserve_the_last_unit_twice(): void
    {
        $user = User::factory()->create();
        $product = Product::factory()->create(['stock' => 1]);
        $env = ['APP_ENV' => 'testing', 'DB_CONNECTION' => 'mysql', 'DB_DATABASE' => 'campnesia_testing', 'DB_HOST' => '127.0.0.1', 'DB_PORT' => '3306', 'DB_USERNAME' => 'root', 'DB_PASSWORD' => '', 'DB_URL' => '', 'CACHE_STORE' => 'array'];
        $start = microtime(true) + 3;
        $args = [PHP_BINARY, base_path('tests/Fixtures/concurrent-order.php'), (string) $product->id, (string) $user->id, (string) $start];
        $first = new Process($args, base_path(), $env, timeout: 60);
        $second = new Process($args, base_path(), $env, timeout: 60);

        $first->start();
        $second->start();
        $first->wait();
        $second->wait();

        $this->assertSame(0, $first->getExitCode(), $first->getErrorOutput());
        $this->assertSame(0, $second->getExitCode(), $second->getErrorOutput());
        $results = [trim($first->getOutput()), trim($second->getOutput())];
        sort($results);
        $this->assertSame(['created', 'stock_rejected'], $results);
        $this->assertDatabaseCount('orders', 1);
        $this->assertDatabaseCount('order_items', 1);
    }
}

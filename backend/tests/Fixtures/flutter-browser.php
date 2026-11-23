<?php

use App\Models\Category;
use App\Models\Product;
use App\Models\User;
use Illuminate\Contracts\Console\Kernel;

require dirname(__DIR__, 2).'/vendor/autoload.php';
$app = require dirname(__DIR__, 2).'/bootstrap/app.php';
$app->make(Kernel::class)->bootstrap();

if (! app()->environment('testing') || config('database.connections.mysql.database') !== 'campnesia_testing' || User::query()->exists()) {
    throw new RuntimeException('Fixture membutuhkan database campnesia_testing yang kosong.');
}

User::factory()->create(['name' => 'Admin pengujian', 'email' => 'admin-flutter-qa@campnesia.test', 'password' => 'TestingOnly123!', 'role' => 'admin']);
User::factory()->create(['name' => 'Penyewa pengujian', 'email' => 'flutter-qa@campnesia.test', 'password' => 'TestingOnly123!', 'phone' => '081234567890']);
$category = Category::factory()->create(['name' => 'Tenda']);
Product::factory()->for($category)->create(['name' => 'Tenda integrasi pengujian', 'price_per_day' => 75000, 'stock' => 8, 'image' => 'products/flutter-catalog/tenda-camping-4-orang.jpg']);
Product::factory()->for($category)->create(['name' => 'Alat tanpa foto pengujian', 'price_per_day' => 25000, 'stock' => 2, 'image' => null]);
echo 'Fixture Flutter siap pada database pengujian.'.PHP_EOL;

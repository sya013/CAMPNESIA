<?php

use App\Models\Category;
use App\Models\Contact;
use App\Models\Favorite;
use App\Models\InternalMessage;
use App\Models\MailboxEntry;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\Product;
use App\Models\Task;
use App\Models\User;
use Illuminate\Contracts\Console\Kernel;

require dirname(__DIR__, 2).'/vendor/autoload.php';
$app = require dirname(__DIR__, 2).'/bootstrap/app.php';
$app->make(Kernel::class)->bootstrap();

if (! app()->environment('testing') || config('database.connections.mysql.database') !== 'campnesia_testing') {
    throw new RuntimeException('Fixture browser hanya boleh digunakan pada campnesia_testing.');
}

if (User::query()->exists()) {
    throw new RuntimeException('Database pengujian belum kosong. Jalankan rangkaian tes sebelum fixture browser.');
}

$admin = User::factory()->create(['name' => 'Administrator pengujian', 'email' => 'dashboard-qa@campnesia.test', 'password' => 'TestingOnly123!', 'role' => 'admin']);
$customer = User::factory()->create(['name' => 'Pelanggan pengujian']);
$category = Category::factory()->create(['name' => 'Tenda pengujian']);
$product = Product::factory()->for($category)->create(['name' => 'Tenda uji empat orang dengan perlengkapan lengkap', 'price_per_day' => 50000, 'stock' => 6]);
Product::factory()->for($category)->create(['name' => 'Matras pengujian', 'stock' => 2]);

$otherAdmin = User::factory()->create(['name' => 'Admin kedua pengujian', 'email' => 'admin-kedua-qa@campnesia.test', 'password' => 'TestingOnly123!', 'role' => 'admin']);
Favorite::query()->create(['user_id' => $admin->id, 'product_id' => $product->id]);
Task::query()->create(['user_id' => $admin->id, 'title' => 'Periksa kondisi tenda pengujian', 'due_date' => today()]);
Contact::query()->create(['name' => 'Pemasok pengujian', 'company' => 'Mitra pengujian', 'email' => 'supplier@example.test', 'created_by' => $admin->id]);
$message = InternalMessage::query()->create(['sender_id' => $otherAdmin->id, 'recipient_id' => $admin->id, 'subject' => 'Persiapan sewa pengujian', 'body' => 'Pesan khusus pengujian. Periksa alat sebelum pengambilan.']);
MailboxEntry::query()->create(['user_id' => $admin->id, 'internal_message_id' => $message->id, 'folder' => 'received']);
MailboxEntry::query()->create(['user_id' => $otherAdmin->id, 'internal_message_id' => $message->id, 'folder' => 'sent', 'read_at' => now()]);

foreach ([['ongoing', -3, -1], ['confirmed', 0, 2], ['ongoing', -2, 0], ['pending', 1, 3], ['completed', -6, -4], ['cancelled', 2, 4], ['confirmed', 1, 3]] as $index => [$status, $startOffset, $endOffset]) {
    $days = $endOffset - $startOffset + 1;
    $order = Order::factory()->for($customer)->create([
        'order_number' => 'CMP-'.today()->format('Ymd').'-QA'.str_pad((string) $index, 3, '0', STR_PAD_LEFT),
        'status' => $status, 'start_date' => today()->addDays($startOffset), 'end_date' => today()->addDays($endOffset),
        'created_at' => now()->subDays($index), 'total_price' => 50000 * $days,
    ]);
    OrderItem::factory()->for($order)->for($product)->create(['product_name' => $product->name, 'category_name' => $category->name, 'quantity' => 1, 'price' => 50000, 'rental_days' => $days, 'subtotal' => 50000 * $days]);
}
echo 'Fixture browser siap pada database pengujian, bukan database utama.'.PHP_EOL;

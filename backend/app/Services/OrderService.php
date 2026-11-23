<?php

namespace App\Services;

use App\Exceptions\StockUnavailableException;
use App\Filament\TablePresentation;
use App\Models\Order;
use App\Models\Product;
use App\Models\User;
use Carbon\CarbonImmutable;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Validator;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class OrderService
{
    public function __construct(private StockAvailability $availability) {}

    public function create(User $user, array $data): Order
    {
        $data = Validator::make($data, [
            'request_key' => ['nullable', 'string', 'regex:/^[A-Za-z0-9_-]{16,80}$/'],
            'payment_option' => ['nullable', Rule::in(['full', 'deposit_50'])],
            'start_date' => ['required', 'date_format:Y-m-d', 'after_or_equal:today'],
            'end_date' => ['required', 'date_format:Y-m-d', 'after_or_equal:start_date', 'before_or_equal:'.today()->addYear()->toDateString()],
            'notes' => ['nullable', 'string', 'max:2000'], 'items' => ['required', 'array', 'min:1', 'max:50'],
            'items.*.product_id' => ['required', 'integer', 'distinct', 'exists:products,id'],
            'items.*.quantity' => ['required', 'integer', 'min:1', 'max:10000'],
        ])->validate();
        for ($attempt = 0; $attempt < 5; $attempt++) {
            try {
                return DB::transaction(function () use ($user, $data): Order {
                    $owner = User::query()->whereKey($user->id)->lockForUpdate()->firstOrFail();
                    abort_if($owner->anonymized_at !== null, 401, 'Sesi berakhir, silakan masuk lagi.');
                    $ids = array_column($data['items'], 'product_id');
                    sort($ids, SORT_NUMERIC);
                    $products = Product::query()->whereIn('id', $ids)->orderBy('id')->lockForUpdate()->get()->keyBy('id');
                    // Read reservations only after acquiring every product lock so retries see the latest committed stock.
                    if (isset($data['request_key'])) {
                        $existing = $user->orders()->where('request_key', $data['request_key'])->first();
                        if ($existing) {
                            $expected = collect($data['items'])->map(fn (array $item): array => [(int) $item['product_id'], (int) $item['quantity']])->sortBy(0)->values()->all();
                            $actual = $existing->items->map(fn ($item): array => [(int) $item->product_id, (int) $item->quantity])->sortBy(0)->values()->all();
                            abort_if($existing->start_date->toDateString() !== $data['start_date'] || $existing->end_date->toDateString() !== $data['end_date'] || ($existing->notes ?? '') !== ($data['notes'] ?? '') || $existing->payment_option !== ($data['payment_option'] ?? null) || $expected !== $actual, 409, 'Kunci pengajuan sudah dipakai untuk isi pesanan yang berbeda.');

                            return $existing->load('items.product', 'user');
                        }
                    }
                    $days = (int) CarbonImmutable::parse($data['start_date'])->diffInDays(CarbonImmutable::parse($data['end_date'])) + 1;
                    $total = 0;
                    $lines = [];
                    foreach ($data['items'] as $index => $item) {
                        $product = $products->get($item['product_id']);
                        if (! $product || ! $product->is_active || ! $product->category?->is_active) {
                            throw ValidationException::withMessages(["items.$index.product_id" => 'Produk atau kategori tidak aktif.']);
                        }
                        $availability = $this->availability->daily($product, $data['start_date'], $data['end_date']);
                        if ($item['quantity'] > $availability['minimum_available']) {
                            $firstUnavailable = collect($availability['days'])->first(fn (array $day): bool => $day['available'] < $item['quantity']);
                            $period = TablePresentation::dateRange($data['start_date'], $data['end_date']);
                            throw new StockUnavailableException("items.$index.quantity", $product->name.' tersisa '.$availability['minimum_available'].' unit pada '.$period.'.', [
                                'product_id' => $product->id, 'product_name' => $product->name,
                                'requested_quantity' => (int) $item['quantity'], 'available_quantity' => $availability['minimum_available'],
                                'start_date' => $data['start_date'], 'end_date' => $data['end_date'], 'first_unavailable_date' => $firstUnavailable['date'],
                            ]);
                        }
                        $subtotal = $product->price_per_day * $item['quantity'] * $days;
                        if ($subtotal > 9000000000000000 || $total > 9000000000000000 - $subtotal) {
                            throw ValidationException::withMessages(['items' => 'Total pesanan melebihi batas yang didukung.']);
                        }
                        $total += $subtotal;
                        $lines[] = ['product_id' => $product->id, 'product_name' => $product->name, 'category_name' => $product->category->name,
                            'quantity' => (int) $item['quantity'], 'price' => $product->price_per_day, 'rental_days' => $days, 'subtotal' => $subtotal];
                    }
                    $order = Order::query()->create([
                        'order_number' => 'CMP-'.now()->format('Ymd').'-'.Str::upper(Str::random(5)),
                        'user_id' => $user->id, 'request_key' => $data['request_key'] ?? null, 'start_date' => $data['start_date'], 'end_date' => $data['end_date'],
                        'total_price' => $total, 'status' => 'pending', 'notes' => $data['notes'] ?? null,
                        'payment_due_at' => now()->addHours(24),
                        'payment_option' => $data['payment_option'] ?? null,
                    ]);
                    $order->items()->createMany($lines);

                    return $order->load('items.product', 'user');
                }, attempts: 3);
            } catch (UniqueConstraintViolationException $exception) {
                if ($attempt === 4) {
                    throw $exception;
                }
            }
        }
        throw new \LogicException('Order creation failed.');
    }
}

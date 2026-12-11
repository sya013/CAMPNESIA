<?php

namespace App\Services;

use App\Models\BusinessSetting;
use App\Models\Order;
use App\Models\Payment;
use App\Models\Product;
use App\Models\User;
use App\Notifications\OrderPaymentReviewed;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\ValidationException;

class PaymentService
{
    public function bank(): array
    {
        $settings = BusinessSetting::query()->find(1);

        return ['bank_name' => $settings?->bank_name ?? 'BCA', 'account_number' => $settings?->bank_account ?? '0001234567',
            'account_holder' => $settings?->bank_holder ?? 'CAMPNESIA RENTAL', 'is_demo' => $settings?->payment_demo ?? true];
    }

    public function submit(Order $order, array $data, UploadedFile $proof): Payment
    {
        $path = null;
        try {
            return DB::transaction(function () use ($order, $data, $proof, &$path): Payment {
                $ids = $order->items()->pluck('product_id')->sort()->values();
                Product::query()->whereIn('id', $ids)->orderBy('id')->lockForUpdate()->get();
                $locked = Order::query()->lockForUpdate()->findOrFail($order->id);
                $existing = $locked->payments()->where('request_key', $data['request_key'])->first();
                if ($existing) {
                    abort_if($existing->amount !== (int) $data['amount'], 409, 'Kunci pembayaran dipakai untuk jumlah berbeda.');

                    return $existing;
                }
                $paid = $locked->paidAmount();
                $remaining = $locked->total_price - $paid;
                $minimum = $paid === 0 ? intdiv($locked->total_price + 1, 2) : $remaining;
                if (! in_array($locked->status, ['pending', 'confirmed'], true) || $locked->paymentExpired() || $remaining <= 0) {
                    throw ValidationException::withMessages(['order' => 'Pesanan tidak dapat menerima pembayaran. Buat pesanan baru jika batas bayar telah lewat.']);
                }
                if ($locked->payments->contains('status', 'pending')) {
                    throw ValidationException::withMessages(['proof' => 'Bukti sebelumnya masih diperiksa.']);
                }
                if ($data['amount'] < $minimum || $data['amount'] > $remaining) {
                    throw ValidationException::withMessages(['amount' => 'Jumlah pembayaran tidak sesuai tagihan.']);
                }
                $bank = $this->bank();
                $path = $proof->store('payment-proofs', 'local');
                abort_unless($path, 500, 'Bukti belum dapat disimpan.');

                return $locked->payments()->create(['request_key' => $data['request_key'], 'amount' => $data['amount'], 'proof_path' => $path,
                    'bank_name' => $bank['bank_name'], 'bank_account' => $bank['account_number'], 'bank_holder' => $bank['account_holder'], 'is_demo' => $bank['is_demo']]);
            }, attempts: 1);
        } catch (\Throwable $exception) {
            if ($path) {
                Storage::disk('local')->delete($path);
            }
            throw $exception;
        }
    }

    public function review(User $actor, Payment $payment, string $status, ?string $note = null): Payment
    {
        abort_unless($actor->role === 'admin', 403);

        return DB::transaction(function () use ($actor, $payment, $status, $note): Payment {
            $ids = $payment->order->items()->pluck('product_id')->sort()->values();
            Product::query()->whereIn('id', $ids)->orderBy('id')->lockForUpdate()->get();
            $order = Order::query()->lockForUpdate()->findOrFail($payment->order_id);
            $locked = Payment::query()->lockForUpdate()->findOrFail($payment->id);
            if ($locked->status !== 'pending' || ! in_array($status, ['approved', 'rejected'], true) || ! in_array($order->status, ['pending', 'confirmed'], true)) {
                throw ValidationException::withMessages(['status' => 'Pembayaran ini tidak dapat diverifikasi lagi.']);
            }
            if ($status === 'rejected' && ! trim($note ?? '')) {
                throw ValidationException::withMessages(['review_note' => 'Isi alasan penolakan.']);
            }
            if ($status === 'approved' && $order->paidAmount() + $locked->amount > $order->total_price) {
                throw ValidationException::withMessages(['amount' => 'Pembayaran melebihi sisa tagihan.']);
            }
            $locked->update(['status' => $status, 'review_note' => $note, 'reviewed_by' => $actor->id, 'reviewed_at' => now()]);
            if ($status === 'approved') {
                $order->update(['status' => 'confirmed', 'payment_due_at' => null]);
            } elseif ($order->paidAmount() === 0) {
                $order->update(['payment_due_at' => now()->addHours(24)]);
            }

            $remaining = max(0, $order->total_price - $order->fresh()->paidAmount());
            $order->user->notify(new OrderPaymentReviewed([
                'type' => 'payment',
                'order_id' => (string) $order->id,
                'title' => $status === 'rejected' ? 'Bukti pembayaran perlu diperbaiki' : ($remaining > 0 ? 'DP diterima' : 'Lunas — siap diambil'),
                'message' => $status === 'rejected'
                    ? 'Pesanan '.$order->order_number.': '.$note
                    : ($remaining > 0
                        ? 'Pesanan '.$order->order_number.': sisa pembayaran Rp'.number_format($remaining, 0, ',', '.').'. Lunasi sebelum mengambil alat.'
                        : 'Pembayaran pesanan '.$order->order_number.' lunas. Lihat informasi pengambilan alat.'),
            ]));

            return $locked;
        }, attempts: 3);
    }
}

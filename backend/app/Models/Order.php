<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Order extends Model
{
    use HasFactory;

    protected $fillable = ['order_number', 'user_id', 'request_key', 'start_date', 'end_date', 'total_price', 'status', 'notes', 'payment_due_at', 'payment_option', 'cancellation_reason'];

    protected function casts(): array
    {
        return ['start_date' => 'immutable_date', 'end_date' => 'immutable_date', 'total_price' => 'integer', 'payment_due_at' => 'immutable_datetime'];
    }

    public const RESERVING_STATUSES = ['pending', 'confirmed', 'ongoing'];

    public const STATUSES = ['pending' => 'Menunggu', 'confirmed' => 'Dikonfirmasi', 'ongoing' => 'Disewa', 'completed' => 'Selesai', 'cancelled' => 'Dibatalkan'];

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function items(): HasMany
    {
        return $this->hasMany(OrderItem::class);
    }

    public function payments(): HasMany
    {
        return $this->hasMany(Payment::class);
    }

    public function paidAmount(): int
    {
        return (int) $this->payments->where('status', 'approved')->sum('amount');
    }

    public function paymentExpired(): bool
    {
        return $this->status === 'pending' && $this->payment_due_at?->isPast()
            && $this->payments->where('status', 'pending')->isEmpty() && $this->paidAmount() === 0;
    }
}

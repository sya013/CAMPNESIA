<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        DB::table('orders')->where('status', 'pending')->whereNull('payment_due_at')
            ->whereNotExists(fn ($query) => $query->selectRaw('1')->from('payments')->whereColumn('payments.order_id', 'orders.id'))
            ->update(['payment_due_at' => now()->addHours(24)]);
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        // Keep deadlines that may already have been used for reservations.
    }
};

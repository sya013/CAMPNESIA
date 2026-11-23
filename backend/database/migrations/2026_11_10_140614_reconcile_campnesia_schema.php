<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {

        Schema::table('products', fn (Blueprint $table) => $table->renameColumn('rental_price', 'price_per_day'));
        Schema::table('order_items', fn (Blueprint $table) => $table->renameColumn('daily_rate', 'price'));
        Schema::table('orders', fn (Blueprint $table) => $table->text('notes')->nullable());
        Schema::table('users', fn (Blueprint $table) => $table->string('phone', 30)->nullable()->default(null)->change());

    }

    public function down(): void
    {

        Schema::table('orders', fn (Blueprint $table) => $table->dropColumn('notes'));
        Schema::table('order_items', fn (Blueprint $table) => $table->renameColumn('price', 'daily_rate'));
        Schema::table('products', fn (Blueprint $table) => $table->renameColumn('price_per_day', 'rental_price'));

    }
};

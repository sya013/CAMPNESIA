<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::table('orders', function (Blueprint $table): void {
            $table->string('payment_option', 20)->nullable();
        });
        Schema::table('business_settings', function (Blueprint $table): void {
            $table->text('pickup_address')->nullable();
            $table->text('operating_hours')->nullable();
            $table->text('pickup_notes')->nullable();
            $table->string('admin_contact', 255)->nullable();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('orders', fn (Blueprint $table) => $table->dropColumn('payment_option'));
        Schema::table('business_settings', fn (Blueprint $table) => $table->dropColumn(['pickup_address', 'operating_hours', 'pickup_notes', 'admin_contact']));
    }
};

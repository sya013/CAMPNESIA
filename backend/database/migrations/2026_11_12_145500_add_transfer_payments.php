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
        Schema::table('orders', fn (Blueprint $table) => $table->timestamp('payment_due_at')->nullable()->index());
        Schema::table('business_settings', function (Blueprint $table) {
            $table->string('bank_name')->default('BCA');
            $table->string('bank_account')->default('0001234567');
            $table->string('bank_holder')->default('CAMPNESIA RENTAL');
            $table->boolean('payment_demo')->default(true);
        });
        Schema::create('payments', function (Blueprint $table) {
            $table->id();
            $table->foreignId('order_id')->constrained()->restrictOnDelete();
            $table->string('request_key', 80);
            $table->unsignedBigInteger('amount');
            $table->string('proof_path');
            $table->string('status')->default('pending')->index();
            $table->string('bank_name');
            $table->string('bank_account');
            $table->string('bank_holder');
            $table->boolean('is_demo');
            $table->text('review_note')->nullable();
            $table->foreignId('reviewed_by')->nullable()->constrained('users')->restrictOnDelete();
            $table->timestamp('reviewed_at')->nullable();
            $table->timestamps();
            $table->unique(['order_id', 'request_key']);
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('payments');
        Schema::table('business_settings', fn (Blueprint $table) => $table->dropColumn(['bank_name', 'bank_account', 'bank_holder', 'payment_demo']));
        Schema::table('orders', fn (Blueprint $table) => $table->dropColumn('payment_due_at'));
    }
};

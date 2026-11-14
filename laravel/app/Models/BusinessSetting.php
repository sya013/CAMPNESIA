<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class BusinessSetting extends Model
{
    use HasFactory;

    protected $fillable = ['name', 'email', 'phone', 'address', 'invoice_footer', 'bank_name', 'bank_account', 'bank_holder', 'payment_demo', 'pickup_address', 'operating_hours', 'pickup_notes', 'admin_contact'];

    protected function casts(): array
    {
        return ['payment_demo' => 'boolean'];
    }
}

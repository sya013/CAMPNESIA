<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Task extends Model
{
    use HasFactory;

    protected $fillable = ['user_id', 'title', 'due_date', 'is_completed', 'is_starred'];

    protected function casts(): array
    {
        return ['due_date' => 'immutable_date', 'is_completed' => 'boolean', 'is_starred' => 'boolean'];
    }
}

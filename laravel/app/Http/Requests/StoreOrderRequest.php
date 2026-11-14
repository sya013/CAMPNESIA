<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Validator;

class StoreOrderRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user() !== null;
    }

    public function rules(): array
    {
        return ['request_key' => ['nullable', 'string', 'regex:/^[A-Za-z0-9_-]{16,80}$/'], 'payment_option' => ['nullable', Rule::in(['full', 'deposit_50'])], 'start_date' => ['required', 'date_format:Y-m-d', 'after_or_equal:today'], 'end_date' => ['required', 'date_format:Y-m-d', 'after_or_equal:start_date', 'before_or_equal:'.today()->addYear()->toDateString()], 'notes' => ['nullable', 'string', 'max:2000'], 'items' => ['required', 'array', 'min:1', 'max:50'], 'items.*.product_id' => ['required', 'integer', 'distinct', 'exists:products,id'], 'items.*.quantity' => ['required', 'integer', 'min:1', 'max:10000']];
    }

    protected function prepareForValidation(): void
    {
        if ($this->hasHeader('Idempotency-Key') && ! $this->exists('request_key')) {
            $this->merge(['request_key' => $this->header('Idempotency-Key')]);
        }
    }

    public function withValidator(Validator $validator): void
    {
        $validator->after(function (Validator $validator): void {
            if ($this->hasHeader('Idempotency-Key') && $this->header('Idempotency-Key') !== $this->input('request_key')) {
                $validator->errors()->add('request_key', 'Kunci pengajuan di header dan isi permintaan harus sama.');
            }
        });
    }
}

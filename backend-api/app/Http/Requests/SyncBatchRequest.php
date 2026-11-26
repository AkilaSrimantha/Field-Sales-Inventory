<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class SyncBatchRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user() !== null;
    }

    public function rules(): array
    {
        return [
            'device_id' => ['nullable', 'string', 'max:120'],
            'orders' => ['sometimes', 'array'],
            'orders.*.client_uuid' => ['required', 'uuid'],
            'orders.*.outlet_id' => ['required', 'integer', 'exists:outlets,id'],
            'orders.*.order_date' => ['required', 'date'],
            'orders.*.discount_amount' => ['nullable', 'numeric', 'min:0'],
            'orders.*.notes' => ['nullable', 'string', 'max:1000'],
            'orders.*.items' => ['required', 'array', 'min:1'],
            'orders.*.items.*.client_uuid' => ['required', 'uuid'],
            'orders.*.items.*.product_id' => ['required', 'integer', 'exists:products,id'],
            'orders.*.items.*.quantity' => ['required', 'integer', 'min:1'],
            'orders.*.items.*.unit_price' => ['required', 'numeric', 'min:0'],

            'gps_logs' => ['sometimes', 'array'],
            'gps_logs.*.client_uuid' => ['required', 'uuid'],
            'gps_logs.*.latitude' => ['required', 'numeric', 'between:-90,90'],
            'gps_logs.*.longitude' => ['required', 'numeric', 'between:-180,180'],
            'gps_logs.*.speed' => ['nullable', 'numeric', 'min:0'],
            'gps_logs.*.battery_level' => ['nullable', 'integer', 'between:0,100'],
            'gps_logs.*.outlet_id' => ['nullable', 'integer', 'exists:outlets,id'],
            'gps_logs.*.event_type' => ['nullable', 'in:tracking,check_in,order_placed'],
            'gps_logs.*.recorded_at' => ['required', 'date'],
        ];
    }
}

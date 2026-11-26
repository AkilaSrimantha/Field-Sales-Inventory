<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class InventoryBatch extends Model
{
    use HasFactory;

    protected $fillable = [
        'product_id',
        'batch_number',
        'quantity_initial',
        'quantity_remaining',
        'cost_price',
        'manufactured_at',
        'expiry_date',
    ];

    protected function casts(): array
    {
        return [
            'quantity_initial' => 'integer',
            'quantity_remaining' => 'integer',
            'cost_price' => 'float',
            'manufactured_at' => 'date',
            'expiry_date' => 'date',
        ];
    }

    public function product(): BelongsTo
    {
        return $this->belongsTo(Product::class);
    }
}

<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Product extends Model
{
    use HasFactory;

    protected $fillable = [
        'sku',
        'name',
        'category',
        'unit',
        'unit_price',
        'reorder_level',
        'is_active',
    ];

    protected $appends = ['total_stock'];

    protected function casts(): array
    {
        return [
            'unit_price' => 'float',
            'reorder_level' => 'integer',
            'is_active' => 'boolean',
        ];
    }

    public function batches(): HasMany
    {
        return $this->hasMany(InventoryBatch::class);
    }

    public function orderItems(): HasMany
    {
        return $this->hasMany(OrderItem::class);
    }

    public function forecasts(): HasMany
    {
        return $this->hasMany(SalesForecast::class);
    }

    public function getTotalStockAttribute(): int
    {
        if ($this->relationLoaded('batches')) {
            return (int) $this->batches->sum('quantity_remaining');
        }

        return (int) $this->batches()->sum('quantity_remaining');
    }
}

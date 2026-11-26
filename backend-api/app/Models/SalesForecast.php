<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class SalesForecast extends Model
{
    use HasFactory;

    protected $fillable = [
        'product_id',
        'forecast_month',
        'predicted_quantity',
        'current_stock',
        'recommended_reorder',
        'confidence_score',
        'trend',
        'reasoning',
        'raw_ai_payload',
    ];

    protected function casts(): array
    {
        return [
            'predicted_quantity' => 'integer',
            'current_stock' => 'integer',
            'recommended_reorder' => 'integer',
            'confidence_score' => 'float',
            'raw_ai_payload' => 'array',
        ];
    }

    public function product(): BelongsTo
    {
        return $this->belongsTo(Product::class);
    }
}

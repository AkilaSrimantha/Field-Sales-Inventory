<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\InventoryBatch;
use App\Models\Product;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ProductController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $query = Product::with(['batches' => function ($q) {
            $q->orderBy('expiry_date');
        }]);

        if ($request->filled('search')) {
            $term = '%'.$request->string('search').'%';
            $query->where(fn ($q) => $q->where('name', 'like', $term)->orWhere('sku', 'like', $term));
        }

        if ($request->boolean('low_stock_only')) {
            $products = $query->get()->filter(fn (Product $p) => $p->total_stock <= $p->reorder_level)->values();

            return response()->json(['data' => $products]);
        }

        return response()->json($query->orderBy('name')->paginate($request->integer('per_page', 50)));
    }

    public function storeBatch(Request $request, Product $product): JsonResponse
    {
        $data = $request->validate([
            'batch_number' => ['required', 'string', 'max:80'],
            'quantity' => ['required', 'integer', 'min:1'],
            'cost_price' => ['nullable', 'numeric', 'min:0'],
            'manufactured_at' => ['nullable', 'date'],
            'expiry_date' => ['nullable', 'date'],
        ]);

        $batch = InventoryBatch::updateOrCreate(
            [
                'product_id' => $product->id,
                'batch_number' => $data['batch_number'],
            ],
            [
                'quantity_initial' => $data['quantity'],
                'quantity_remaining' => $data['quantity'],
                'cost_price' => $data['cost_price'] ?? 0,
                'manufactured_at' => $data['manufactured_at'] ?? null,
                'expiry_date' => $data['expiry_date'] ?? null,
            ]
        );

        $product->touch();

        return response()->json($batch->load('product'), 201);
    }
}

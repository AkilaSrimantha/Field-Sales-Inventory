<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\InventoryBatch;
use App\Models\Order;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class OrderController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $query = Order::with(['user:id,name,territory', 'outlet:id,code,name,city,route_name', 'items.product:id,sku,name,unit'])
            ->latest('order_date');

        if ($request->filled('sync_status')) {
            $query->where('sync_status', $request->string('sync_status'));
        }

        if ($request->filled('status')) {
            $query->where('status', $request->string('status'));
        }

        if ($request->filled('user_id')) {
            $query->where('user_id', $request->integer('user_id'));
        }

        if ($request->filled('date')) {
            $query->whereDate('order_date', $request->string('date'));
        }

        return response()->json($query->paginate($request->integer('per_page', 25)));
    }

    public function show(Order $order): JsonResponse
    {
        return response()->json(
            $order->load(['user:id,name,territory', 'outlet', 'items.product'])
        );
    }

    public function resolveConflict(Request $request, Order $order): JsonResponse
    {
        $data = $request->validate([
            'resolution' => ['required', 'in:accept_partial,allocate_and_confirm,cancel'],
            'notes' => ['nullable', 'string', 'max:500'],
        ]);

        if ($order->sync_status !== 'conflict') {
            return response()->json(['message' => 'Order is not in conflict state.'], 422);
        }

        DB::transaction(function () use ($order, $data) {
            if ($data['resolution'] === 'cancel') {
                $order->update([
                    'status' => 'cancelled',
                    'sync_status' => 'synced',
                    'conflict_reason' => 'Cancelled by head office: '.($data['notes'] ?? 'Out of stock'),
                ]);

                return;
            }

            // Allocate whatever stock is currently available
            $order->load('items');
            $newSubtotal = 0.0;

            foreach ($order->items as $item) {
                $batches = InventoryBatch::where('product_id', $item->product_id)
                    ->where('quantity_remaining', '>', 0)
                    ->orderByRaw('CASE WHEN expiry_date IS NULL THEN 1 ELSE 0 END, expiry_date ASC')
                    ->lockForUpdate()
                    ->get();

                $available = (int) $batches->sum('quantity_remaining');
                $fulfilledQty = $data['resolution'] === 'accept_partial'
                    ? min($item->quantity, $available)
                    : $item->quantity;

                if ($data['resolution'] === 'allocate_and_confirm' && $available < $item->quantity) {
                    abort(422, "Insufficient stock to confirm full quantity for product ID {$item->product_id}.");
                }

                $remaining = $fulfilledQty;
                foreach ($batches as $batch) {
                    if ($remaining <= 0) {
                        break;
                    }
                    $take = min($batch->quantity_remaining, $remaining);
                    if ($take > 0) {
                        $batch->decrement('quantity_remaining', $take);
                        $remaining -= $take;
                    }
                }

                $item->update([
                    'quantity' => $fulfilledQty,
                    'line_total' => $fulfilledQty * $item->unit_price,
                ]);
                $newSubtotal += $fulfilledQty * $item->unit_price;
            }

            $order->update([
                'subtotal' => $newSubtotal,
                'total_amount' => max(0, $newSubtotal - $order->discount_amount),
                'status' => 'confirmed',
                'sync_status' => 'synced',
                'conflict_reason' => null,
                'notes' => trim(($order->notes ?? '')."\n[Resolved: {$data['resolution']}] ".($data['notes'] ?? '')),
            ]);
        });

        return response()->json($order->fresh(['items.product', 'outlet', 'user']));
    }
}

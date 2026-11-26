<?php

namespace App\Services;

use App\Models\GpsLog;
use App\Models\InventoryBatch;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\Outlet;
use App\Models\Product;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Support\Facades\DB;

class OfflineSyncService
{
    /**
     * Process an offline sync push batch from a mobile device.
     * Enforces idempotency via client_uuid and resolves stock conflicts atomically.
     */
    public function pushBatch(User $user, array $payload): array
    {
        if (! empty($payload['device_id'])) {
            $user->forceFill(['device_id' => $payload['device_id']])->save();
        }

        $orderResults = [];
        foreach ($payload['orders'] ?? [] as $orderData) {
            $orderResults[] = $this->processOfflineOrder($user, $orderData);
        }

        $acceptedGpsUuids = $this->processGpsLogs($user, $payload['gps_logs'] ?? []);

        return [
            'server_time' => now()->toIso8601String(),
            'orders' => $orderResults,
            'gps_logs_accepted' => $acceptedGpsUuids,
        ];
    }

    /**
     * Pull delta changes modified after $lastSyncedAt.
     */
    public function pullDelta(User $user, ?string $lastSyncedAt): array
    {
        $since = $lastSyncedAt ? Carbon::parse($lastSyncedAt) : Carbon::createFromTimestamp(0);

        $products = Product::with(['batches' => function ($query) {
            $query->where('quantity_remaining', '>', 0)->orderBy('expiry_date');
        }])
            ->where('updated_at', '>', $since)
            ->get();

        $outlets = Outlet::where('updated_at', '>', $since)->get();

        $orderUpdates = Order::with('items')
            ->where('user_id', $user->id)
            ->where('updated_at', '>', $since)
            ->get();

        return [
            'server_time' => now()->toIso8601String(),
            'last_synced_at' => $lastSyncedAt,
            'products' => $products,
            'outlets' => $outlets,
            'orders' => $orderUpdates,
        ];
    }

    private function processOfflineOrder(User $user, array $orderData): array
    {
        // Idempotency: return existing result if client_uuid was already processed
        $existing = Order::where('client_uuid', $orderData['client_uuid'])->first();
        if ($existing) {
            return [
                'client_uuid' => $existing->client_uuid,
                'server_id' => $existing->id,
                'order_number' => $existing->order_number,
                'sync_status' => $existing->sync_status,
                'conflict_reason' => $existing->conflict_reason,
            ];
        }

        return DB::transaction(function () use ($user, $orderData) {
            $subtotal = 0.0;
            $conflicts = [];
            $lockedBatchesByProduct = [];

            foreach ($orderData['items'] as $item) {
                $productId = (int) $item['product_id'];
                $qtyRequested = (int) $item['quantity'];
                $subtotal += $qtyRequested * (float) $item['unit_price'];

                $batches = InventoryBatch::where('product_id', $productId)
                    ->where('quantity_remaining', '>', 0)
                    ->orderByRaw('CASE WHEN expiry_date IS NULL THEN 1 ELSE 0 END, expiry_date ASC')
                    ->lockForUpdate()
                    ->get();

                $available = (int) $batches->sum('quantity_remaining');
                if ($available < $qtyRequested) {
                    $product = Product::find($productId);
                    $sku = $product ? $product->sku : "ID:{$productId}";
                    $conflicts[] = "{$sku} requested {$qtyRequested}, available {$available}";
                }

                $lockedBatchesByProduct[$productId] = $batches;
            }

            $discount = (float) ($orderData['discount_amount'] ?? 0);
            $totalAmount = max(0, $subtotal - $discount);
            $hasConflict = count($conflicts) > 0;

            $order = Order::create([
                'client_uuid' => $orderData['client_uuid'],
                'order_number' => $this->generateOrderNumber(),
                'user_id' => $user->id,
                'outlet_id' => $orderData['outlet_id'],
                'subtotal' => $subtotal,
                'discount_amount' => $discount,
                'total_amount' => $totalAmount,
                'status' => $hasConflict ? 'on_hold' : 'confirmed',
                'sync_status' => $hasConflict ? 'conflict' : 'synced',
                'conflict_reason' => $hasConflict ? implode('; ', $conflicts) : null,
                'notes' => $orderData['notes'] ?? null,
                'order_date' => Carbon::parse($orderData['order_date']),
                'synced_at' => now(),
            ]);

            foreach ($orderData['items'] as $item) {
                $qty = (int) $item['quantity'];
                $unitPrice = (float) $item['unit_price'];

                OrderItem::create([
                    'client_uuid' => $item['client_uuid'],
                    'order_id' => $order->id,
                    'product_id' => $item['product_id'],
                    'quantity' => $qty,
                    'unit_price' => $unitPrice,
                    'line_total' => $qty * $unitPrice,
                ]);

                // Deduct stock in FEFO order only when full order has no stock conflict
                if (! $hasConflict) {
                    $remainingToDeduct = $qty;
                    foreach ($lockedBatchesByProduct[(int) $item['product_id']] as $batch) {
                        if ($remainingToDeduct <= 0) {
                            break;
                        }
                        $take = min($batch->quantity_remaining, $remainingToDeduct);
                        if ($take > 0) {
                            $batch->decrement('quantity_remaining', $take);
                            $remainingToDeduct -= $take;
                        }
                    }
                }
            }

            return [
                'client_uuid' => $order->client_uuid,
                'server_id' => $order->id,
                'order_number' => $order->order_number,
                'sync_status' => $order->sync_status,
                'conflict_reason' => $order->conflict_reason,
            ];
        });
    }

    private function processGpsLogs(User $user, array $logs): array
    {
        $accepted = [];
        foreach ($logs as $log) {
            GpsLog::firstOrCreate(
                ['client_uuid' => $log['client_uuid']],
                [
                    'user_id' => $user->id,
                    'outlet_id' => $log['outlet_id'] ?? null,
                    'latitude' => $log['latitude'],
                    'longitude' => $log['longitude'],
                    'speed' => $log['speed'] ?? null,
                    'battery_level' => $log['battery_level'] ?? null,
                    'event_type' => $log['event_type'] ?? 'tracking',
                    'recorded_at' => Carbon::parse($log['recorded_at']),
                ]
            );
            $accepted[] = $log['client_uuid'];
        }

        return $accepted;
    }

    private function generateOrderNumber(): string
    {
        $prefix = 'ORD-'.now()->format('Ymd');
        $sequence = str_pad((string) (Order::whereDate('created_at', today())->count() + 1), 4, '0', STR_PAD_LEFT);

        return "{$prefix}-{$sequence}-".strtoupper(substr(bin2hex(random_bytes(2)), 0, 3));
    }
}

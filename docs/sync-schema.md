# Offline Sync Schema & Conflict Resolution

## 1. Sync State Machine

| State | Meaning | Mobile Action |
|---|---|---|
| `pending` | Created offline in Drift SQLite (`isSynced = false`) | Queued for background push when connectivity returns |
| `synced` | Accepted and persisted on Laravel + MySQL | Marked `isSynced = true`, `syncedAt` updated |
| `conflict` | Server detected insufficient stock across FEFO batches | Surfaced in Sync Queue screen & Head Office Dashboard for resolution |

## 2. Idempotency via `client_uuid`

- Every offline order, order item, and GPS point carries a v4 UUID generated on the device.
- MySQL enforces `UNIQUE (client_uuid)` on `orders`, `order_items`, and `gps_logs`.
- If a mobile retry occurs after a network timeout, the backend detects the existing `client_uuid` and returns the prior result without duplicating stock deductions.

## 3. Stock Conflict Resolution Algorithm (`OfflineSyncService`)

1. Open a database transaction (`DB::transaction`).
2. Lock relevant `inventory_batches` rows for each ordered product in FEFO order (`expiry_date ASC`, `lockForUpdate()`).
3. Sum `quantity_remaining` across active batches.
4. If every line item has sufficient stock:
   - Deduct quantities from batches in FEFO order.
   - Save order with `sync_status = 'synced'` and `status = 'confirmed'`.
5. If any line item exceeds remaining stock:
   - Do **not** deduct negative inventory.
   - Persist the order with `sync_status = 'conflict'`, `status = 'on_hold'`, and a structured `conflict_reason` detailing requested vs. available units per SKU.
   - Head office admins can resolve via `/api/v1/orders/{order}/resolve-conflict`.

## 4. Delta Watermark (`last_synced_at`)

- Mobile stores `last_synced_at` in local preferences / `sync_metadata`.
- On `GET /api/v1/sync/pull`, Laravel queries `updated_at > last_synced_at` (including soft-deleted records if needed) and returns `server_time` as the new watermark.

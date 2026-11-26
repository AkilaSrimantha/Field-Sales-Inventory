# REST API Contracts (`/api/v1`)

All protected endpoints require `Authorization: Bearer <sanctum_token>` and `Accept: application/json`.

## 1. Authentication

### `POST /api/v1/auth/login`
Request:
```json
{
  "email": "rep1@distribution.lk",
  "password": "password",
  "device_id": "android-pixel7-01"
}
```
Response (`200 OK`):
```json
{
  "token": "1|laravel_sanctum_token...",
  "user": {
    "id": 2,
    "name": "Kasun Perera",
    "email": "rep1@distribution.lk",
    "role": "sales_rep",
    "territory": "North Central"
  }
}
```

### `POST /api/v1/auth/logout`
Revokes the active token.

---

## 2. Delta Sync Engine

### `POST /api/v1/sync/push`
Uploads offline-created orders and GPS logs in a single batch.
```json
{
  "device_id": "android-pixel7-01",
  "orders": [
    {
      "client_uuid": "9c21d1a8-8b14-4d9a-a2a0-4456a7c89101",
      "outlet_id": 12,
      "order_date": "2026-11-26T10:15:00Z",
      "discount_amount": 250.0,
      "notes": "Delivered at Kandy road shop",
      "items": [
        {
          "client_uuid": "a1b2c3d4-0001-4000-8000-000000000001",
          "product_id": 4,
          "quantity": 10,
          "unit_price": 450.0
        }
      ]
    }
  ],
  "gps_logs": [
    {
      "client_uuid": "g1b2c3d4-0001-4000-8000-000000000002",
      "latitude": 7.2906,
      "longitude": 80.6337,
      "speed": 34.5,
      "battery_level": 78,
      "outlet_id": 12,
      "event_type": "check_in",
      "recorded_at": "2026-11-26T10:14:10Z"
    }
  ]
}
```
Response (`200 OK`):
```json
{
  "server_time": "2026-11-26T16:57:00Z",
  "orders": [
    {
      "client_uuid": "9c21d1a8-8b14-4d9a-a2a0-4456a7c89101",
      "server_id": 104,
      "order_number": "ORD-20261126-0104",
      "sync_status": "synced",
      "conflict_reason": null
    }
  ],
  "gps_logs_accepted": [
    "g1b2c3d4-0001-4000-8000-000000000002"
  ]
}
```

### `GET /api/v1/sync/pull?last_synced_at=2026-11-25T00:00:00Z`
Returns delta changes for products, inventory batches, outlets, and order status updates modified after `last_synced_at`.

---

## 3. Products & Inventory

- `GET /api/v1/products` — Paginated product catalog with total available stock & batches.
- `POST /api/v1/products/{product}/batches` — Head office batch stock allocation.

## 4. Orders

- `GET /api/v1/orders` — List orders (filterable by `status`, `sync_status`, `rep_id`, `date`).
- `POST /api/v1/orders/{order}/resolve-conflict` — Head office resolution (`accept_partial`, `backorder`, `cancel`).

## 5. GPS Route Tracking

- `GET /api/v1/route-logs?rep_id=2&date=2026-11-26` — Polyline route logs & shop check-ins.
- `GET /api/v1/route-logs/live` — Latest position per active field rep.

## 6. AI Demand Forecasting

- `GET /api/v1/forecasts?month=2026-12` — Predicted top-selling items and reorder suggestions.
- `POST /api/v1/forecasts/generate` — Trigger AI forecast computation immediately.

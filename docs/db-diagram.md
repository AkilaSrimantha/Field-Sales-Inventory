# Database Entity-Relationship Diagram

```mermaid
erDiagram
    USERS ||--o{ ORDERS : places
    USERS ||--o{ GPS_LOGS : records
    OUTLETS ||--o{ ORDERS : receives
    OUTLETS ||--o{ GPS_LOGS : "check_in"
    PRODUCTS ||--o{ INVENTORY_BATCHES : has
    PRODUCTS ||--o{ ORDER_ITEMS : "ordered_in"
    PRODUCTS ||--o{ SALES_FORECASTS : "forecasted_for"
    ORDERS ||--|{ ORDER_ITEMS : contains

    USERS {
        bigint id PK
        string name
        string email UK
        string role
        string territory
        string device_id
    }

    OUTLETS {
        bigint id PK
        string code UK
        string name
        string owner_name
        string phone
        string address
        decimal latitude
        decimal longitude
        string route_name
        timestamp updated_at
    }

    PRODUCTS {
        bigint id PK
        string sku UK
        string name
        string category
        string unit
        decimal unit_price
        integer reorder_level
        boolean is_active
        timestamp updated_at
    }

    INVENTORY_BATCHES {
        bigint id PK
        bigint product_id FK
        string batch_number
        integer quantity_initial
        integer quantity_remaining
        date expiry_date
        timestamp updated_at
    }

    ORDERS {
        bigint id PK
        uuid client_uuid UK
        string order_number UK
        bigint user_id FK
        bigint outlet_id FK
        decimal subtotal
        decimal discount_amount
        decimal total_amount
        string status
        string sync_status
        text conflict_reason
        timestamp order_date
        timestamp synced_at
    }

    ORDER_ITEMS {
        bigint id PK
        uuid client_uuid UK
        bigint order_id FK
        bigint product_id FK
        integer quantity
        decimal unit_price
        decimal line_total
    }

    GPS_LOGS {
        bigint id PK
        uuid client_uuid UK
        bigint user_id FK
        bigint outlet_id FK
        decimal latitude
        decimal longitude
        decimal speed
        integer battery_level
        string event_type
        timestamp recorded_at
    }

    SALES_FORECASTS {
        bigint id PK
        bigint product_id FK
        string forecast_month
        integer predicted_quantity
        integer current_stock
        integer recommended_reorder
        decimal confidence_score
        string trend
        text reasoning
        json raw_ai_payload
    }
```

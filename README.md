# Offline-First Field Sales & Inventory Management Platform

Monorepo containing the complete Offline-First Field Sales & Inventory Management system tailored for distribution companies operating in areas with intermittent or zero cellular connectivity.

## Architecture Overview

```
field-sales-platform/
├── backend-api/                 # Laravel 11 REST API + MySQL + Gemini AI Forecasting
├── mobile-app/                  # Flutter Offline-First App (Drift/SQLite + Riverpod)
├── web-dashboard/               # React (Vite + TypeScript) Head Office Dashboard
└── docs/                        # API Contracts, Sync Schema & DB Diagrams
```

## Key Architectural Guarantees

1. **Client-Generated UUIDs (`client_uuid`)**: Orders, order items, and GPS logs are generated offline on mobile with UUID v4 so inserts never depend on MySQL auto-increment IDs.
2. **Delta Sync (`last_synced_at`)**: Both push and pull endpoints exchange only records modified after the client's `last_synced_at` watermark.
3. **Stock Conflict Resolution**: When two field reps sell the remaining stock offline, `OfflineSyncService` wraps allocation in `DB::transaction()` with `lockForUpdate()`, fulfills available stock or marks the order `conflict` with structured resolution details instead of silently corrupting inventory.
4. **AI Sales Forecasting**: `RunMonthlyForecast` / `AiForecastService` aggregates the last 6 months of sales history as JSON and queries Gemini API for structured JSON demand predictions and reorder quantities stored in `sales_forecasts`.

## Quick Start

- **Documentation**: See [`docs/README.md`](docs/README.md), [`docs/api-contracts.md`](docs/api-contracts.md), and [`docs/sync-schema.md`](docs/sync-schema.md).
- **Backend**: `cd backend-api && cp .env.example .env && composer install && php artisan key:generate && php artisan migrate --seed && php artisan serve`
- **Web Dashboard**: `cd web-dashboard && cp .env.example .env && npm install && npm run dev`
- **Mobile App**: `cd mobile-app && flutter pub get && dart run build_runner build --delete-conflicting-outputs && flutter run`

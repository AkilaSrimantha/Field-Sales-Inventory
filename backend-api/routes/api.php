<?php

use App\Http\Controllers\Api\V1\AuthController;
use App\Http\Controllers\Api\V1\ForecastController;
use App\Http\Controllers\Api\V1\OrderController;
use App\Http\Controllers\Api\V1\ProductController;
use App\Http\Controllers\Api\V1\RouteLogController;
use App\Http\Controllers\Api\V1\SyncController;
use App\Models\Outlet;
use Illuminate\Support\Facades\Route;

Route::prefix('v1')->group(function () {
    Route::post('/auth/login', [AuthController::class, 'login']);

    Route::middleware('auth:sanctum')->group(function () {
        Route::get('/auth/me', [AuthController::class, 'me']);
        Route::post('/auth/logout', [AuthController::class, 'logout']);

        // Offline-first Delta Sync
        Route::post('/sync/push', [SyncController::class, 'push']);
        Route::get('/sync/pull', [SyncController::class, 'pull']);

        // Outlets
        Route::get('/outlets', fn () => response()->json(['data' => Outlet::orderBy('name')->get()]));

        // Products & Batch Stock
        Route::get('/products', [ProductController::class, 'index']);
        Route::post('/products/{product}/batches', [ProductController::class, 'storeBatch']);

        // Orders & Stock Conflict Resolution
        Route::get('/orders', [OrderController::class, 'index']);
        Route::get('/orders/{order}', [OrderController::class, 'show']);
        Route::post('/orders/{order}/resolve-conflict', [OrderController::class, 'resolveConflict']);

        // GPS Route Tracking
        Route::get('/route-logs', [RouteLogController::class, 'index']);
        Route::get('/route-logs/live', [RouteLogController::class, 'livePositions']);

        // AI Demand Forecasting
        Route::get('/forecasts', [ForecastController::class, 'index']);
        Route::post('/forecasts/generate', [ForecastController::class, 'generate']);
    });
});

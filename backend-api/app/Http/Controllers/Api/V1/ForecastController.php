<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\SalesForecast;
use App\Services\AiForecastService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ForecastController extends Controller
{
    public function __construct(private readonly AiForecastService $forecastService) {}

    public function index(Request $request): JsonResponse
    {
        $month = $request->string('month')->toString() ?: now()->addMonth()->format('Y-m');

        $forecasts = SalesForecast::with('product:id,sku,name,category,unit,unit_price,reorder_level')
            ->where('forecast_month', $month)
            ->orderByDesc('predicted_quantity')
            ->get();

        return response()->json([
            'forecast_month' => $month,
            'data' => $forecasts,
        ]);
    }

    public function generate(Request $request): JsonResponse
    {
        $data = $request->validate([
            'month' => ['nullable', 'regex:/^\d{4}-\d{2}$/'],
        ]);

        $forecasts = $this->forecastService->generateMonthlyForecast($data['month'] ?? null);

        return response()->json([
            'message' => 'AI sales forecast generated successfully.',
            'count' => $forecasts->count(),
            'data' => $forecasts->sortByDesc('predicted_quantity')->values(),
        ]);
    }
}

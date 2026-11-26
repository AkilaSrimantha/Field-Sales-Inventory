<?php

namespace App\Services;

use App\Models\OrderItem;
use App\Models\Product;
use App\Models\SalesForecast;
use Carbon\Carbon;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

class AiForecastService
{
    /**
     * Aggregate the last 6 months of sales history and generate next month's
     * demand forecast using Gemini API (with statistical fallback if offline/unconfigured).
     */
    public function generateMonthlyForecast(?string $targetMonth = null): Collection
    {
        $forecastMonth = $targetMonth ?? now()->addMonth()->format('Y-m');
        $historyStart = now()->subMonths(6)->startOfMonth();

        $salesHistory = $this->buildSixMonthSalesHistory($historyStart);
        $aiPredictions = $this->requestGeminiPredictions($forecastMonth, $salesHistory);

        if (empty($aiPredictions)) {
            $aiPredictions = $this->computeStatisticalFallback($salesHistory);
        }

        $saved = collect();
        foreach ($aiPredictions as $item) {
            $product = Product::with('batches')->find($item['product_id']);
            if (! $product) {
                continue;
            }

            $currentStock = $product->total_stock;
            $predictedQty = max(0, (int) $item['predicted_quantity']);
            $recommendedReorder = max(0, ($predictedQty + $product->reorder_level) - $currentStock);

            $forecast = SalesForecast::updateOrCreate(
                [
                    'product_id' => $product->id,
                    'forecast_month' => $forecastMonth,
                ],
                [
                    'predicted_quantity' => $predictedQty,
                    'current_stock' => $currentStock,
                    'recommended_reorder' => $recommendedReorder,
                    'confidence_score' => (float) ($item['confidence_score'] ?? 0.82),
                    'trend' => $item['trend'] ?? 'stable',
                    'reasoning' => $item['reasoning'] ?? 'Forecast derived from 6-month territory sales velocity.',
                    'raw_ai_payload' => $item,
                ]
            );

            $saved->push($forecast->load('product'));
        }

        return $saved;
    }

    private function buildSixMonthSalesHistory(Carbon $since): array
    {
        $rows = OrderItem::query()
            ->selectRaw('order_items.product_id, DATE_FORMAT(orders.order_date, "%Y-%m") as month, SUM(order_items.quantity) as total_qty, SUM(order_items.line_total) as total_revenue')
            ->join('orders', 'orders.id', '=', 'order_items.order_id')
            ->where('orders.status', '!=', 'cancelled')
            ->where('orders.order_date', '>=', $since)
            ->groupBy('order_items.product_id', 'month')
            ->orderBy('month')
            ->get();

        $products = Product::with('batches')->where('is_active', true)->get();

        return $products->map(function (Product $product) use ($rows) {
            $monthly = $rows->where('product_id', $product->id)
                ->mapWithKeys(fn ($r) => [$r->month => (int) $r->total_qty])
                ->toArray();

            return [
                'product_id' => $product->id,
                'sku' => $product->sku,
                'name' => $product->name,
                'category' => $product->category,
                'current_stock' => $product->total_stock,
                'reorder_level' => $product->reorder_level,
                'monthly_quantities' => $monthly,
            ];
        })->values()->toArray();
    }

    private function requestGeminiPredictions(string $forecastMonth, array $salesHistory): array
    {
        $apiKey = config('services.gemini.api_key');
        if (empty($apiKey) || empty($salesHistory)) {
            return [];
        }

        $model = config('services.gemini.model', 'gemini-2.5-flash');
        $endpoint = rtrim((string) config('services.gemini.endpoint'), '/');
        $url = "{$endpoint}/{$model}:generateContent?key={$apiKey}";

        $prompt = "You are a supply-chain demand forecasting engine for a Sri Lankan FMCG distribution company. "
            ."Given the past 6 months of product sales history JSON below, predict demand for {$forecastMonth}. "
            ."Return ONLY a JSON array where each element has: "
            ."product_id (integer), predicted_quantity (integer), confidence_score (0.0-1.0), "
            ."trend ('rising'|'stable'|'declining'), reasoning (short string).\n\n"
            ."Sales History JSON:\n".json_encode($salesHistory);

        try {
            $response = Http::timeout(25)->post($url, [
                'contents' => [
                    ['parts' => [['text' => $prompt]]],
                ],
                'generationConfig' => [
                    'responseMimeType' => 'application/json',
                    'temperature' => 0.2,
                ],
            ]);

            if (! $response->successful()) {
                Log::warning('Gemini forecast API returned non-200 status', ['status' => $response->status()]);
                return [];
            }

            $text = data_get($response->json(), 'candidates.0.content.parts.0.text');
            $decoded = json_decode((string) $text, true);

            return is_array($decoded) ? $decoded : [];
        } catch (\Throwable $e) {
            Log::warning('Gemini forecast request failed, using statistical fallback', ['error' => $e->getMessage()]);
            return [];
        }
    }

    private function computeStatisticalFallback(array $salesHistory): array
    {
        return array_map(function (array $entry) {
            $quantities = array_values($entry['monthly_quantities']);
            $count = count($quantities);

            if ($count === 0) {
                return [
                    'product_id' => $entry['product_id'],
                    'predicted_quantity' => max(10, (int) $entry['reorder_level']),
                    'confidence_score' => 0.55,
                    'trend' => 'stable',
                    'reasoning' => 'Baseline estimate from reorder level (no prior 6-month sales).',
                ];
            }

            // Weighted moving average giving higher weight to recent months
            $weightedSum = 0.0;
            $weightTotal = 0.0;
            foreach ($quantities as $index => $qty) {
                $weight = $index + 1;
                $weightedSum += $qty * $weight;
                $weightTotal += $weight;
            }
            $wma = $weightedSum / max(1.0, $weightTotal);

            $first = $quantities[0];
            $last = $quantities[$count - 1];
            $trend = 'stable';
            if ($count >= 2 && $last > $first * 1.1) {
                $trend = 'rising';
                $wma *= 1.08;
            } elseif ($count >= 2 && $last < $first * 0.9) {
                $trend = 'declining';
                $wma *= 0.94;
            }

            return [
                'product_id' => $entry['product_id'],
                'predicted_quantity' => (int) round($wma),
                'confidence_score' => $count >= 3 ? 0.78 : 0.64,
                'trend' => $trend,
                'reasoning' => 'Weighted 6-month moving average adjusted for recent momentum.',
            ];
        }, $salesHistory);
    }
}

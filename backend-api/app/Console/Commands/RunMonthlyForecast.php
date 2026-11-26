<?php

namespace App\Console\Commands;

use App\Services\AiForecastService;
use Illuminate\Console\Command;

class RunMonthlyForecast extends Command
{
    protected $signature = 'forecast:run {--month= : Target YYYY-MM forecast month}';

    protected $description = 'Run monthly AI sales demand forecasting using 6-month historical order data and Gemini API';

    public function handle(AiForecastService $forecastService): int
    {
        $month = $this->option('month');
        $this->info('Generating sales demand forecast...');

        $results = $forecastService->generateMonthlyForecast($month);

        $this->info("Generated {$results->count()} product forecasts.");

        return self::SUCCESS;
    }
}

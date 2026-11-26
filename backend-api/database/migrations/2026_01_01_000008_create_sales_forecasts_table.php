<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('sales_forecasts', function (Blueprint $table) {
            $table->id();
            $table->foreignId('product_id')->constrained()->cascadeOnDelete();
            $table->string('forecast_month', 7); // YYYY-MM
            $table->unsignedInteger('predicted_quantity');
            $table->unsignedInteger('current_stock')->default(0);
            $table->unsignedInteger('recommended_reorder')->default(0);
            $table->decimal('confidence_score', 4, 2)->default(0.80);
            $table->string('trend', 20)->default('stable'); // rising, stable, declining
            $table->text('reasoning')->nullable();
            $table->json('raw_ai_payload')->nullable();
            $table->timestamps();

            $table->unique(['product_id', 'forecast_month']);
            $table->index('forecast_month');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('sales_forecasts');
    }
};

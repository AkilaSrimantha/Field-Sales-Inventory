<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('inventory_batches', function (Blueprint $table) {
            $table->id();
            $table->foreignId('product_id')->constrained()->cascadeOnDelete();
            $table->string('batch_number');
            $table->unsignedInteger('quantity_initial');
            $table->unsignedInteger('quantity_remaining');
            $table->decimal('cost_price', 12, 2)->default(0);
            $table->date('manufactured_at')->nullable();
            $table->date('expiry_date')->nullable();
            $table->timestamps();

            $table->unique(['product_id', 'batch_number']);
            $table->index(['product_id', 'expiry_date']);
            $table->index('updated_at');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('inventory_batches');
    }
};

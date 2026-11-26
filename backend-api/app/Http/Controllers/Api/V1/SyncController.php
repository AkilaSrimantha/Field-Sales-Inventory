<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\SyncBatchRequest;
use App\Services\OfflineSyncService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class SyncController extends Controller
{
    public function __construct(private readonly OfflineSyncService $syncService) {}

    public function push(SyncBatchRequest $request): JsonResponse
    {
        $result = $this->syncService->pushBatch($request->user(), $request->validated());

        return response()->json($result);
    }

    public function pull(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'last_synced_at' => ['nullable', 'date'],
        ]);

        $result = $this->syncService->pullDelta(
            $request->user(),
            $validated['last_synced_at'] ?? null
        );

        return response()->json($result);
    }
}

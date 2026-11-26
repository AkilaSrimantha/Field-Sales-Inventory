<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\GpsLog;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class RouteLogController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $query = GpsLog::with(['user:id,name,territory', 'outlet:id,code,name,address'])
            ->orderBy('recorded_at');

        if ($request->filled('user_id')) {
            $query->where('user_id', $request->integer('user_id'));
        }

        if ($request->filled('date')) {
            $query->whereDate('recorded_at', $request->string('date'));
        }

        return response()->json(['data' => $query->get()]);
    }

    public function livePositions(): JsonResponse
    {
        $reps = User::role('sales_rep')
            ->where('is_active', true)
            ->get(['id', 'name', 'phone', 'territory'])
            ->map(function (User $rep) {
                $latest = GpsLog::with('outlet:id,name')
                    ->where('user_id', $rep->id)
                    ->latest('recorded_at')
                    ->first();

                return [
                    'rep_id' => $rep->id,
                    'name' => $rep->name,
                    'phone' => $rep->phone,
                    'territory' => $rep->territory,
                    'latest_location' => $latest,
                ];
            });

        return response()->json(['data' => $reps]);
    }
}

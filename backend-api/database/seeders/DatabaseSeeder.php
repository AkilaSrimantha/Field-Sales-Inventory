<?php

namespace Database\Seeders;

use App\Models\GpsLog;
use App\Models\InventoryBatch;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\Outlet;
use App\Models\Product;
use App\Models\User;
use App\Services\AiForecastService;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;
use Spatie\Permission\Models\Role;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        $adminRole = Role::firstOrCreate(['name' => 'admin', 'guard_name' => 'web']);
        $repRole = Role::firstOrCreate(['name' => 'sales_rep', 'guard_name' => 'web']);

        $admin = User::firstOrCreate(
            ['email' => 'admin@fieldsales.lk'],
            [
                'name' => 'Head Office Admin',
                'phone' => '+94 11 234 5678',
                'territory' => 'Colombo HQ',
                'password' => Hash::make('password'),
            ]
        );
        $admin->assignRole($adminRole);

        $rep1 = User::firstOrCreate(
            ['email' => 'kasun@fieldsales.lk'],
            [
                'name' => 'Kasun Perera',
                'phone' => '+94 77 456 1234',
                'territory' => 'Kandy / Central',
                'password' => Hash::make('password'),
            ]
        );
        $rep1->assignRole($repRole);

        $rep2 = User::firstOrCreate(
            ['email' => 'nimal@fieldsales.lk'],
            [
                'name' => 'Nimal Jayawardena',
                'phone' => '+94 71 987 6543',
                'territory' => 'Anuradhapura / North Central',
                'password' => Hash::make('password'),
            ]
        );
        $rep2->assignRole($repRole);

        $outlets = collect([
            ['code' => 'OUT-001', 'name' => 'Lanka Super Mart', 'owner_name' => 'S. Ratnayake', 'phone' => '081-2233445', 'address' => '142 Peradeniya Rd, Kandy', 'city' => 'Kandy', 'route_name' => 'Kandy Town Route', 'latitude' => 7.2906, 'longitude' => 80.6337, 'credit_limit' => 250000],
            ['code' => 'OUT-002', 'name' => 'Rajarata Traders', 'owner_name' => 'M. Bandara', 'phone' => '025-2221199', 'address' => '45 Maithripala Senanayake Mw, Anuradhapura', 'city' => 'Anuradhapura', 'route_name' => 'NCP Main Route', 'latitude' => 8.3114, 'longitude' => 80.4037, 'credit_limit' => 180000],
            ['code' => 'OUT-003', 'name' => 'Dambulla Agro Stores', 'owner_name' => 'R. Wijesinghe', 'phone' => '066-2284512', 'address' => '88 Kurunegala Rd, Dambulla', 'city' => 'Dambulla', 'route_name' => 'Matale-Dambulla Route', 'latitude' => 7.8742, 'longitude' => 80.6511, 'credit_limit' => 150000],
            ['code' => 'OUT-004', 'name' => 'Perera Wholesale', 'owner_name' => 'P. Perera', 'phone' => '037-2228877', 'address' => '19 Colombo Rd, Kurunegala', 'city' => 'Kurunegala', 'route_name' => 'Wayamba Route', 'latitude' => 7.4863, 'longitude' => 80.3623, 'credit_limit' => 300000],
        ])->map(fn ($o) => Outlet::firstOrCreate(['code' => $o['code']], $o));

        $products = collect([
            ['sku' => 'SKU-TEA-400', 'name' => 'Ceylon Gold Tea 400g', 'category' => 'Beverages', 'unit' => 'pack', 'unit_price' => 680, 'reorder_level' => 60],
            ['sku' => 'SKU-MLK-400', 'name' => 'Highland Full Cream Milk 400g', 'category' => 'Dairy', 'unit' => 'pack', 'unit_price' => 1150, 'reorder_level' => 80],
            ['sku' => 'SKU-BSC-200', 'name' => 'Cream Cracker Family 200g', 'category' => 'Biscuits', 'unit' => 'pkt', 'unit_price' => 320, 'reorder_level' => 100],
            ['sku' => 'SKU-OIL-1L', 'name' => 'Pure Coconut Oil 1L', 'category' => 'Cooking', 'unit' => 'btl', 'unit_price' => 1450, 'reorder_level' => 45],
            ['sku' => 'SKU-NDL-400', 'name' => 'Kurakkan Instant Noodles 400g', 'category' => 'Dry Food', 'unit' => 'pkt', 'unit_price' => 490, 'reorder_level' => 50],
        ])->map(function ($p, $idx) {
            $product = Product::firstOrCreate(['sku' => $p['sku']], $p);
            InventoryBatch::firstOrCreate(
                ['product_id' => $product->id, 'batch_number' => 'BCH-2026-0'.($idx + 1)],
                [
                    'quantity_initial' => 240,
                    'quantity_remaining' => $idx === 3 ? 25 : 180,
                    'cost_price' => $p['unit_price'] * 0.78,
                    'manufactured_at' => now()->subDays(30),
                    'expiry_date' => now()->addMonths(8 + $idx),
                ]
            );

            return $product;
        });

        // Seed 6 months of historical orders so AI Forecasting works immediately
        if (Order::count() === 0) {
            for ($m = 5; $m >= 0; $m--) {
                $orderDate = now()->subMonths($m)->startOfMonth()->addDays(10);
                $order = Order::create([
                    'client_uuid' => (string) Str::uuid(),
                    'order_number' => 'ORD-SEED-'.str_pad((string) (6 - $m), 4, '0', STR_PAD_LEFT),
                    'user_id' => $m % 2 === 0 ? $rep1->id : $rep2->id,
                    'outlet_id' => $outlets[$m % $outlets->count()]->id,
                    'subtotal' => 0,
                    'discount_amount' => 0,
                    'total_amount' => 0,
                    'status' => 'confirmed',
                    'sync_status' => 'synced',
                    'order_date' => $orderDate,
                    'synced_at' => $orderDate,
                ]);

                $subtotal = 0;
                foreach ($products as $pIdx => $product) {
                    $qty = 25 + ((5 - $m) * (8 + $pIdx * 3));
                    $line = $qty * $product->unit_price;
                    $subtotal += $line;

                    OrderItem::create([
                        'client_uuid' => (string) Str::uuid(),
                        'order_id' => $order->id,
                        'product_id' => $product->id,
                        'quantity' => $qty,
                        'unit_price' => $product->unit_price,
                        'line_total' => $line,
                    ]);
                }

                $order->update(['subtotal' => $subtotal, 'total_amount' => $subtotal]);
            }

            // Seed a conflict order example
            $conflictOrder = Order::create([
                'client_uuid' => (string) Str::uuid(),
                'order_number' => 'ORD-CONF-0001',
                'user_id' => $rep2->id,
                'outlet_id' => $outlets[1]->id,
                'subtotal' => 43500,
                'discount_amount' => 0,
                'total_amount' => 43500,
                'status' => 'on_hold',
                'sync_status' => 'conflict',
                'conflict_reason' => 'SKU-OIL-1L requested 30, available 25',
                'order_date' => now()->subHours(2),
                'synced_at' => now()->subMinutes(15),
            ]);
            OrderItem::create([
                'client_uuid' => (string) Str::uuid(),
                'order_id' => $conflictOrder->id,
                'product_id' => $products[3]->id,
                'quantity' => 30,
                'unit_price' => $products[3]->unit_price,
                'line_total' => 43500,
            ]);

            // Seed GPS route breadcrumbs
            $routePoints = [
                [$rep1->id, $outlets[0]->id, 7.2850, 80.6250, 'tracking', 180],
                [$rep1->id, $outlets[0]->id, 7.2906, 80.6337, 'check_in', 140],
                [$rep1->id, $outlets[2]->id, 7.5600, 80.6420, 'tracking', 90],
                [$rep1->id, $outlets[2]->id, 7.8742, 80.6511, 'order_placed', 35],
                [$rep2->id, $outlets[1]->id, 8.2950, 80.3910, 'tracking', 120],
                [$rep2->id, $outlets[1]->id, 8.3114, 80.4037, 'check_in', 20],
            ];
            foreach ($routePoints as [$uid, $oid, $lat, $lng, $evt, $minsAgo]) {
                GpsLog::create([
                    'client_uuid' => (string) Str::uuid(),
                    'user_id' => $uid,
                    'outlet_id' => $oid,
                    'latitude' => $lat,
                    'longitude' => $lng,
                    'speed' => $evt === 'tracking' ? 38.5 : 0,
                    'battery_level' => 82,
                    'event_type' => $evt,
                    'recorded_at' => now()->subMinutes($minsAgo),
                ]);
            }

            app(AiForecastService::class)->generateMonthlyForecast();
        }
    }
}

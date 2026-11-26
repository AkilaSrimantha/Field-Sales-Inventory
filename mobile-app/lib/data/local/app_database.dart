import 'package:drift/drift.dart';

import 'connection/db_connection_stub.dart'
    if (dart.library.io) 'connection/db_connection_native.dart'
    if (dart.library.html) 'connection/db_connection_web.dart';
import 'tables/gps_logs_table.dart';
import 'tables/orders_table.dart';
import 'tables/outlets_table.dart';
import 'tables/products_table.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [Products, Outlets, Orders, OrderItems, GpsLogs])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(openConnection());

  @override
  int get schemaVersion => 1;

  Future<List<Product>> getAllProducts() =>
      (select(products)..orderBy([(t) => OrderingTerm.asc(t.name)])).get();

  Future<List<Outlet>> getAllOutlets() =>
      (select(outlets)..orderBy([(t) => OrderingTerm.asc(t.name)])).get();

  Future<List<Order>> getAllOrders() =>
      (select(orders)..orderBy([(t) => OrderingTerm.desc(t.orderDate)])).get();

  Future<List<Order>> getPendingOrders() => (select(orders)
        ..where((t) => t.isSynced.equals(false))
        ..orderBy([(t) => OrderingTerm.asc(t.orderDate)]))
      .get();

  Future<List<OrderItem>> getItemsForOrder(String orderClientUuid) =>
      (select(orderItems)..where((t) => t.orderClientUuid.equals(orderClientUuid))).get();

  Future<List<GpsLog>> getPendingGpsLogs() =>
      (select(gpsLogs)..where((t) => t.isSynced.equals(false))).get();

  Future<void> upsertProducts(List<ProductsCompanion> rows) async {
    await batch((batch) {
      batch.insertAllOnConflictUpdate(products, rows);
    });
  }

  Future<void> upsertOutlets(List<OutletsCompanion> rows) async {
    await batch((batch) {
      batch.insertAllOnConflictUpdate(outlets, rows);
    });
  }

  Future<void> insertOrderWithItems({
    required OrdersCompanion order,
    required List<OrderItemsCompanion> items,
  }) async {
    await transaction(() async {
      await into(orders).insert(order);
      for (final item in items) {
        await into(orderItems).insert(item);
        // Optimistically decrement local cached stock
        final product = await (select(products)..where((p) => p.id.equals(item.productId.value)))
            .getSingleOrNull();
        if (product != null) {
          final nextStock = (product.totalStock - item.quantity.value).clamp(0, 999999);
          await (update(products)..where((p) => p.id.equals(product.id)))
              .write(ProductsCompanion(totalStock: Value(nextStock)));
        }
      }
    });
  }

  Future<void> markOrderSynced({
    required String clientUuid,
    required int serverId,
    required String orderNumber,
    required String syncStatus,
    String? conflictReason,
  }) async {
    await (update(orders)..where((t) => t.clientUuid.equals(clientUuid))).write(
      OrdersCompanion(
        serverId: Value(serverId),
        orderNumber: Value(orderNumber),
        syncStatus: Value(syncStatus),
        conflictReason: Value(conflictReason),
        isSynced: Value(syncStatus == 'synced'),
        syncedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> insertGpsLog({
    required String clientUuid,
    required double latitude,
    required double longitude,
    int? outletId,
    double? speed,
    int? batteryLevel,
    String eventType = 'tracking',
  }) async {
    await into(gpsLogs).insert(
      GpsLogsCompanion.insert(
        clientUuid: clientUuid,
        outletId: Value(outletId),
        latitude: latitude,
        longitude: longitude,
        speed: Value(speed),
        batteryLevel: Value(batteryLevel),
        eventType: Value(eventType),
        recordedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> markGpsLogsSynced(List<String> uuids) async {
    if (uuids.isEmpty) return;
    await (update(gpsLogs)..where((t) => t.clientUuid.isIn(uuids)))
        .write(const GpsLogsCompanion(isSynced: Value(true)));
  }
}

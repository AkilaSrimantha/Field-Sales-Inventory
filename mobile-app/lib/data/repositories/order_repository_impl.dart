import 'package:drift/drift.dart';
import '../../core/services/location_service.dart';
import '../../core/sync/sync_engine.dart';
import '../../core/sync/sync_status.dart';
import '../../core/utils/uuid_generator.dart';
import '../../domain/entities/order_entity.dart';
import '../../domain/repositories/order_repository.dart';
import '../local/app_database.dart';

class OrderRepositoryImpl implements OrderRepository {
  OrderRepositoryImpl({
    required AppDatabase db,
    required SyncEngine syncEngine,
    required LocationService locationService,
  })  : _db = db,
        _syncEngine = syncEngine,
        _locationService = locationService;

  final AppDatabase _db;
  final SyncEngine _syncEngine;
  final LocationService _locationService;

  @override
  Future<OrderEntity> createOfflineOrder({
    required int outletId,
    required List<OrderItemEntity> items,
    double discountAmount = 0,
    String? notes,
  }) async {
    final orderUuid = UuidGenerator.v4();
    final now = DateTime.now();
    final subtotal = items.fold<double>(0, (sum, i) => sum + i.lineTotal);
    final total = (subtotal - discountAmount).clamp(0.0, double.infinity);

    final itemCompanions = items
        .map((i) => OrderItemsCompanion.insert(
              clientUuid: i.clientUuid.isEmpty ? UuidGenerator.v4() : i.clientUuid,
              orderClientUuid: orderUuid,
              productId: i.productId,
              productName: i.productName,
              quantity: i.quantity,
              unitPrice: i.unitPrice,
              lineTotal: i.lineTotal,
            ))
        .toList();

    // 1. Persist locally in Drift SQLite first (offline-first)
    await _db.insertOrderWithItems(
      order: OrdersCompanion.insert(
        clientUuid: orderUuid,
        outletId: outletId,
        subtotal: subtotal,
        discountAmount: Value(discountAmount),
        totalAmount: total,
        notes: Value(notes),
        syncStatus: const Value('pending'),
        isSynced: const Value(false),
        orderDate: Value(now),
      ),
      items: itemCompanions,
    );

    // 2. Capture GPS check-in event (non-blocking if GPS disabled)
    await _locationService
        .recordOutletCheckIn(outletId: outletId, eventType: 'order_placed')
        .catchError((_) {});

    // 3. Opportunistically trigger background sync if online
    _syncEngine.syncNow().catchError((_) => null);

    return OrderEntity(
      clientUuid: orderUuid,
      outletId: outletId,
      subtotal: subtotal,
      discountAmount: discountAmount,
      totalAmount: total,
      notes: notes,
      syncStatus: SyncStatus.pending,
      isSynced: false,
      orderDate: now,
      items: items,
    );
  }

  @override
  Future<List<OrderEntity>> getLocalOrders() async {
    final rows = await _db.getAllOrders();
    return _mapOrders(rows);
  }

  @override
  Future<List<OrderEntity>> getPendingOrders() async {
    final rows = await _db.getPendingOrders();
    return _mapOrders(rows);
  }

  Future<List<OrderEntity>> _mapOrders(List<Order> rows) async {
    final results = <OrderEntity>[];
    for (final row in rows) {
      final items = await _db.getItemsForOrder(row.clientUuid);
      results.add(
        OrderEntity(
          clientUuid: row.clientUuid,
          serverId: row.serverId,
          orderNumber: row.orderNumber,
          outletId: row.outletId,
          subtotal: row.subtotal,
          discountAmount: row.discountAmount,
          totalAmount: row.totalAmount,
          notes: row.notes,
          syncStatus: SyncStatus.fromString(row.syncStatus),
          conflictReason: row.conflictReason,
          isSynced: row.isSynced,
          orderDate: row.orderDate,
          syncedAt: row.syncedAt,
          items: items
              .map((i) => OrderItemEntity(
                    clientUuid: i.clientUuid,
                    productId: i.productId,
                    productName: i.productName,
                    quantity: i.quantity,
                    unitPrice: i.unitPrice,
                    lineTotal: i.lineTotal,
                  ))
              .toList(),
        ),
      );
    }
    return results;
  }
}

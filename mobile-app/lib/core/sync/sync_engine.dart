import 'dart:async';
import 'package:drift/drift.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/local/app_database.dart';
import '../../data/remote/sync_remote_datasource.dart';
import '../network/connectivity_service.dart';

class SyncSummary {
  const SyncSummary({
    required this.pushedOrders,
    required this.pushedGpsLogs,
    required this.conflicts,
    required this.pulledProducts,
    required this.pulledOutlets,
    required this.syncedAt,
  });

  final int pushedOrders;
  final int pushedGpsLogs;
  final int conflicts;
  final int pulledProducts;
  final int pulledOutlets;
  final DateTime syncedAt;
}

class SyncEngine {
  SyncEngine({
    required AppDatabase db,
    required SyncRemoteDatasource remote,
    required ConnectivityService connectivity,
  })  : _db = db,
        _remote = remote,
        _connectivity = connectivity;

  final AppDatabase _db;
  final SyncRemoteDatasource _remote;
  final ConnectivityService _connectivity;

  StreamSubscription<bool>? _connectivitySub;
  bool _isSyncing = false;

  void startAutoSyncListener({void Function(SyncSummary)? onSynced}) {
    _connectivitySub?.cancel();
    _connectivitySub = _connectivity.onStatusChanged.listen((online) async {
      if (online) {
        final summary = await syncNow();
        if (summary != null) {
          onSynced?.call(summary);
        }
      }
    });
  }

  Future<SyncSummary?> syncNow() async {
    if (_isSyncing || !await _connectivity.isOnline) {
      return null;
    }

    _isSyncing = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastSyncedAt = prefs.getString('last_synced_at');
      final deviceId = prefs.getString('device_id') ?? 'flutter-device';

      // 1. Push unsynced local orders and GPS logs
      final pendingOrders = await _db.getPendingOrders();
      final pendingGps = await _db.getPendingGpsLogs();

      var conflicts = 0;
      var pushedOrders = 0;
      var pushedGps = 0;

      if (pendingOrders.isNotEmpty || pendingGps.isNotEmpty) {
        final orderPayloads = <Map<String, dynamic>>[];
        for (final order in pendingOrders) {
          final items = await _db.getItemsForOrder(order.clientUuid);
          orderPayloads.add({
            'client_uuid': order.clientUuid,
            'outlet_id': order.outletId,
            'order_date': order.orderDate.toUtc().toIso8601String(),
            'discount_amount': order.discountAmount,
            'notes': order.notes,
            'items': items
                .map((i) => {
                      'client_uuid': i.clientUuid,
                      'product_id': i.productId,
                      'quantity': i.quantity,
                      'unit_price': i.unitPrice,
                    })
                .toList(),
          });
        }

        final gpsPayloads = pendingGps
            .map((g) => {
                  'client_uuid': g.clientUuid,
                  'outlet_id': g.outletId,
                  'latitude': g.latitude,
                  'longitude': g.longitude,
                  'speed': g.speed,
                  'battery_level': g.batteryLevel,
                  'event_type': g.eventType,
                  'recorded_at': g.recordedAt.toUtc().toIso8601String(),
                })
            .toList();

        final pushResult = await _remote.pushBatch(
          deviceId: deviceId,
          orders: orderPayloads,
          gpsLogs: gpsPayloads,
        );

        final returnedOrders = (pushResult['orders'] as List? ?? []);
        for (final res in returnedOrders) {
          final status = res['sync_status'] as String;
          if (status == 'conflict') conflicts++;
          pushedOrders++;
          await _db.markOrderSynced(
            clientUuid: res['client_uuid'] as String,
            serverId: res['server_id'] as int,
            orderNumber: res['order_number'] as String,
            syncStatus: status,
            conflictReason: res['conflict_reason'] as String?,
          );
        }

        final acceptedGps = List<String>.from(pushResult['gps_logs_accepted'] as List? ?? []);
        pushedGps = acceptedGps.length;
        await _db.markGpsLogsSynced(acceptedGps);
      }

      // 2. Pull delta updates modified after last_synced_at
      final delta = await _remote.pullDelta(lastSyncedAt: lastSyncedAt);
      final rawProducts = List<Map<String, dynamic>>.from(delta['products'] as List? ?? []);
      final rawOutlets = List<Map<String, dynamic>>.from(delta['outlets'] as List? ?? []);

      if (rawProducts.isNotEmpty) {
        await _db.upsertProducts(
          rawProducts
              .map((p) => ProductsCompanion.insert(
                    id: Value(p['id'] as int),
                    sku: p['sku'] as String,
                    name: p['name'] as String,
                    category: Value(p['category'] as String?),
                    unit: Value((p['unit'] as String?) ?? 'pcs'),
                    unitPrice: (p['unit_price'] as num).toDouble(),
                    totalStock: Value((p['total_stock'] as num?)?.toInt() ?? 0),
                    reorderLevel: Value((p['reorder_level'] as num?)?.toInt() ?? 20),
                    isActive: Value((p['is_active'] as bool?) ?? true),
                  ))
              .toList(),
        );
      }

      if (rawOutlets.isNotEmpty) {
        await _db.upsertOutlets(
          rawOutlets
              .map((o) => OutletsCompanion.insert(
                    id: Value(o['id'] as int),
                    code: o['code'] as String,
                    name: o['name'] as String,
                    ownerName: Value(o['owner_name'] as String?),
                    phone: Value(o['phone'] as String?),
                    address: o['address'] as String,
                    city: Value(o['city'] as String?),
                    routeName: Value(o['route_name'] as String?),
                    latitude: Value((o['latitude'] as num?)?.toDouble()),
                    longitude: Value((o['longitude'] as num?)?.toDouble()),
                    creditLimit: Value((o['credit_limit'] as num?)?.toDouble() ?? 0),
                  ))
              .toList(),
        );
      }

      final serverTime = delta['server_time'] as String?;
      if (serverTime != null) {
        await prefs.setString('last_synced_at', serverTime);
      }

      return SyncSummary(
        pushedOrders: pushedOrders,
        pushedGpsLogs: pushedGps,
        conflicts: conflicts,
        pulledProducts: rawProducts.length,
        pulledOutlets: rawOutlets.length,
        syncedAt: DateTime.now(),
      );
    } finally {
      _isSyncing = false;
    }
  }

  void dispose() {
    _connectivitySub?.cancel();
  }
}

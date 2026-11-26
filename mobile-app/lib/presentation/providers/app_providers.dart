import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/connectivity_service.dart';
import '../../core/network/dio_client.dart';
import '../../core/services/location_service.dart';
import '../../core/services/thermal_printer_service.dart';
import '../../core/sync/sync_engine.dart';
import '../../data/local/app_database.dart';
import '../../data/remote/sync_remote_datasource.dart';
import '../../data/repositories/order_repository_impl.dart';
import '../../data/repositories/product_repository_impl.dart';
import '../../domain/entities/order_entity.dart';
import '../../domain/entities/outlet_entity.dart';
import '../../domain/entities/product_entity.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final dioClientProvider = Provider<DioClient>((ref) => DioClient());
final connectivityServiceProvider = Provider<ConnectivityService>((ref) => ConnectivityService());

final onlineStatusProvider = StreamProvider<bool>((ref) {
  return ref.watch(connectivityServiceProvider).onStatusChanged;
});

final syncRemoteDatasourceProvider = Provider<SyncRemoteDatasource>((ref) {
  return SyncRemoteDatasource(ref.watch(dioClientProvider));
});

final syncEngineProvider = Provider<SyncEngine>((ref) {
  final engine = SyncEngine(
    db: ref.watch(appDatabaseProvider),
    remote: ref.watch(syncRemoteDatasourceProvider),
    connectivity: ref.watch(connectivityServiceProvider),
  );
  ref.onDispose(engine.dispose);
  return engine;
});

final locationServiceProvider = Provider<LocationService>((ref) {
  return LocationService(ref.watch(appDatabaseProvider));
});

final thermalPrinterServiceProvider = Provider<ThermalPrinterService>((ref) {
  return ThermalPrinterService();
});

final productRepositoryProvider = Provider<ProductRepositoryImpl>((ref) {
  return ProductRepositoryImpl(ref.watch(appDatabaseProvider));
});

final orderRepositoryProvider = Provider<OrderRepositoryImpl>((ref) {
  return OrderRepositoryImpl(
    db: ref.watch(appDatabaseProvider),
    syncEngine: ref.watch(syncEngineProvider),
    locationService: ref.watch(locationServiceProvider),
  );
});

final productsProvider = FutureProvider<List<ProductEntity>>((ref) {
  return ref.watch(productRepositoryProvider).getLocalProducts();
});

final outletsProvider = FutureProvider<List<OutletEntity>>((ref) {
  return ref.watch(productRepositoryProvider).getLocalOutlets();
});

final ordersProvider = FutureProvider<List<OrderEntity>>((ref) {
  return ref.watch(orderRepositoryProvider).getLocalOrders();
});

final pendingOrdersProvider = FutureProvider<List<OrderEntity>>((ref) {
  return ref.watch(orderRepositoryProvider).getPendingOrders();
});

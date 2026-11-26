import '../entities/order_entity.dart';

abstract class OrderRepository {
  Future<OrderEntity> createOfflineOrder({
    required int outletId,
    required List<OrderItemEntity> items,
    double discountAmount = 0,
    String? notes,
  });

  Future<List<OrderEntity>> getLocalOrders();
  Future<List<OrderEntity>> getPendingOrders();
}

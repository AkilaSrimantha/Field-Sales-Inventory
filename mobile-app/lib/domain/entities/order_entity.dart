import '../../core/sync/sync_status.dart';

class OrderItemEntity {
  const OrderItemEntity({
    required this.clientUuid,
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
    required this.lineTotal,
  });

  final String clientUuid;
  final int productId;
  final String productName;
  final int quantity;
  final double unitPrice;
  final double lineTotal;
}

class OrderEntity {
  const OrderEntity({
    required this.clientUuid,
    this.serverId,
    this.orderNumber,
    required this.outletId,
    required this.subtotal,
    required this.discountAmount,
    required this.totalAmount,
    this.notes,
    required this.syncStatus,
    this.conflictReason,
    required this.isSynced,
    required this.orderDate,
    this.syncedAt,
    required this.items,
  });

  final String clientUuid;
  final int? serverId;
  final String? orderNumber;
  final int outletId;
  final double subtotal;
  final double discountAmount;
  final double totalAmount;
  final String? notes;
  final SyncStatus syncStatus;
  final String? conflictReason;
  final bool isSynced;
  final DateTime orderDate;
  final DateTime? syncedAt;
  final List<OrderItemEntity> items;
}

import 'package:drift/drift.dart';

class Orders extends Table {
  TextColumn get clientUuid => text()();
  IntColumn get serverId => integer().nullable()();
  TextColumn get orderNumber => text().nullable()();
  IntColumn get outletId => integer()();
  RealColumn get subtotal => real()();
  RealColumn get discountAmount => real().withDefault(const Constant(0))();
  RealColumn get totalAmount => real()();
  TextColumn get notes => text().nullable()();
  TextColumn get syncStatus => text().withDefault(const Constant('pending'))();
  TextColumn get conflictReason => text().nullable()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  DateTimeColumn get orderDate => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get syncedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {clientUuid};
}

class OrderItems extends Table {
  TextColumn get clientUuid => text()();
  TextColumn get orderClientUuid => text()();
  IntColumn get productId => integer()();
  TextColumn get productName => text()();
  IntColumn get quantity => integer()();
  RealColumn get unitPrice => real()();
  RealColumn get lineTotal => real()();

  @override
  Set<Column> get primaryKey => {clientUuid};
}

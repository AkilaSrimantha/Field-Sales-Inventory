import 'package:drift/drift.dart';

class GpsLogs extends Table {
  TextColumn get clientUuid => text()();
  IntColumn get outletId => integer().nullable()();
  RealColumn get latitude => real()();
  RealColumn get longitude => real()();
  RealColumn get speed => real().nullable()();
  IntColumn get batteryLevel => integer().nullable()();
  TextColumn get eventType => text().withDefault(const Constant('tracking'))();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  DateTimeColumn get recordedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {clientUuid};
}

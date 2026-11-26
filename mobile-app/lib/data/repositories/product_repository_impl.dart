import '../../domain/entities/outlet_entity.dart';
import '../../domain/entities/product_entity.dart';
import '../../domain/repositories/product_repository.dart';
import '../local/app_database.dart';

class ProductRepositoryImpl implements ProductRepository {
  ProductRepositoryImpl(this._db);

  final AppDatabase _db;

  @override
  Future<List<ProductEntity>> getLocalProducts() async {
    final rows = await _db.getAllProducts();
    return rows
        .map((p) => ProductEntity(
              id: p.id,
              sku: p.sku,
              name: p.name,
              category: p.category,
              unit: p.unit,
              unitPrice: p.unitPrice,
              totalStock: p.totalStock,
              reorderLevel: p.reorderLevel,
            ))
        .toList();
  }

  @override
  Future<List<OutletEntity>> getLocalOutlets() async {
    final rows = await _db.getAllOutlets();
    return rows
        .map((o) => OutletEntity(
              id: o.id,
              code: o.code,
              name: o.name,
              ownerName: o.ownerName,
              phone: o.phone,
              address: o.address,
              city: o.city,
              routeName: o.routeName,
              latitude: o.latitude,
              longitude: o.longitude,
            ))
        .toList();
  }
}

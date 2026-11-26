import '../entities/outlet_entity.dart';
import '../entities/product_entity.dart';

abstract class ProductRepository {
  Future<List<ProductEntity>> getLocalProducts();
  Future<List<OutletEntity>> getLocalOutlets();
}

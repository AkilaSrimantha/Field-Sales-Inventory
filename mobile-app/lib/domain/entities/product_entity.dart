class ProductEntity {
  const ProductEntity({
    required this.id,
    required this.sku,
    required this.name,
    this.category,
    required this.unit,
    required this.unitPrice,
    required this.totalStock,
    required this.reorderLevel,
  });

  final int id;
  final String sku;
  final String name;
  final String? category;
  final String unit;
  final double unitPrice;
  final int totalStock;
  final int reorderLevel;
}

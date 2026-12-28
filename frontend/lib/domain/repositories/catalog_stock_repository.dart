import '../models/app_models.dart';

/// Antarmuka repository katalog produk, resep, dan stok bahan baku.
abstract interface class CatalogStockRepository {
  Future<List<ProductItemData>> getProducts();

  Future<ProductItemData?> getProductById(String id);

  Future<ProductItemData> saveProduct(ProductItemData product);

  Future<void> deleteProduct(String id);

  Future<List<StockItemData>> getStockItems();

  Future<List<MasterItemData>> getMasterItems();

  Future<void> adjustStock({
    required String itemMasterId,
    required double delta,
    String reason = 'adjust',
  });

  Future<void> updateStockMinThreshold({
    required String itemMasterId,
    required double minStock,
  });
}

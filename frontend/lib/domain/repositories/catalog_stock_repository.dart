import '../models/app_models.dart';

/// Antarmuka repository katalog produk, resep, dan stok bahan baku.
abstract interface class CatalogStockRepository {
  Future<List<ProductItemData>> getProducts();

  Future<ProductItemData?> getProductById(String id);

  Future<ProductItemData> saveProduct(ProductItemData product);

  Future<void> deleteProduct(String id);

  Future<List<StockItemData>> getStockItems();

  Future<StockItemData> adjustStock(
    String itemId,
    double deltaQty, {
    String reason = 'adjust',
  });
}

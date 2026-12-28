part of 'remote_repositories.dart';

class RemoteCatalogStockRepository implements CatalogStockRepository {
  RemoteCatalogStockRepository(this._api, this._localStore);

  final BussnApiClient _api;
  final DemoLocalStore _localStore;

  @override
  Future<List<ProductItemData>> getProducts() async {
    if (!await _api.hasToken()) return _localStore.products;
    try {
      final res = await _api.get('/products') as Map<String, dynamic>;
      final items = (res['items'] as List<dynamic>? ?? const []).map((raw) {
        final m = raw as Map<String, dynamic>;
        final rawRecipes = (m['recipe'] as List<dynamic>? ?? const []);
        final ingredients = rawRecipes.map((r) {
          final rm = r as Map<String, dynamic>;
          final qtyNum = double.tryParse('${rm['qty_per_unit']}') ?? 1.0;
          final unitPrice = (rm['last_unit_price'] as num?)?.toInt() ?? 0;
          final qtyStr = qtyNum == qtyNum.roundToDouble()
              ? qtyNum.toInt().toString()
              : qtyNum.toString();
          return RecipeIngredientData(
            itemMasterId: rm['item_master_id'] as String?,
            name: (rm['canonical_name'] as String?) ?? 'Bahan',
            qty: qtyStr,
            unit: (rm['unit'] as String?) ?? 'pcs',
            costEstimate: (qtyNum * unitPrice).round(),
            unitPrice: unitPrice,
          );
        }).toList();
        return ProductItemData(
          id: m['id'] as String,
          name: m['name'] as String,
          category: 'Produk',
          sellPrice: (m['price'] as num).toInt(),
          packagingCost: (m['kemasan_cost'] as num?)?.toInt() ?? 0,
          ingredients: ingredients,
          demoHppOverride: (m['hpp'] as num?)?.toInt(),
        );
      }).toList();
      return items;
    } on ApiException catch (e) {
      if (e.statusCode == 404) return const [];
      rethrow;
    }
  }

  @override
  Future<ProductItemData?> getProductById(String id) async {
    final list = await getProducts();
    for (final p in list) {
      if (p.id == id) return p;
    }
    return null;
  }

  @override
  Future<ProductItemData> saveProduct(ProductItemData product) async {
    final recipePayload = product.ingredients
        .where((i) => i.itemMasterId != null && i.itemMasterId!.isNotEmpty)
        .map((i) {
          final parsedQty =
              double.tryParse(i.qty.replaceAll(',', '.').trim()) ?? 1.0;
          return {
            'item_master_id': i.itemMasterId,
            'qty_per_unit': parsedQty > 0 ? parsedQty : 1.0,
          };
        })
        .toList();
    final body = {
      'name': product.name,
      'price': product.sellPrice,
      'kemasan_cost': product.packagingCost,
      'recipe': recipePayload,
    };
    final isServerUuid = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    ).hasMatch(product.id);
    final Map<String, dynamic> res;
    if (!isServerUuid) {
      res = await _api.post('/products', body: body) as Map<String, dynamic>;
    } else {
      res = await _api.put('/products/${product.id}', body: body)
          as Map<String, dynamic>;
    }
    return ProductItemData(
      id: res['id'] as String,
      name: res['name'] as String,
      category: product.category,
      sellPrice: (res['price'] as num).toInt(),
      packagingCost: (res['kemasan_cost'] as num?)?.toInt() ?? 0,
      ingredients: product.ingredients,
      demoHppOverride: (res['hpp'] as num?)?.toInt(),
    );
  }

  @override
  Future<void> deleteProduct(String id) async {
    await _api.delete('/products/$id');
  }

  @override
  Future<List<StockItemData>> getStockItems() async {
    if (!await _api.hasToken()) return _localStore.stockItems;
    try {
      final res = await _api.get('/stock') as Map<String, dynamic>;
      return (res['items'] as List<dynamic>? ?? const []).map((raw) {
        final m = raw as Map<String, dynamic>;
        return StockItemData(
          id: m['id'] as String,
          name: m['canonical_name'] as String,
          quantity: double.tryParse('${m['stock_qty']}') ?? 0,
          unit: (m['unit'] as String?) ?? 'pcs',
          minThreshold: 3,
          lastPriceText: '-',
        );
      }).toList();
    } on ApiException catch (e) {
      if (e.statusCode == 404) return const [];
      rethrow;
    }
  }

  @override
  Future<List<MasterItemData>> getMasterItems() async {
    if (!await _api.hasToken()) return const [];
    try {
      final res = await _api.get('/items') as Map<String, dynamic>;
      return (res['items'] as List<dynamic>? ?? const []).map((raw) {
        final m = raw as Map<String, dynamic>;
        return MasterItemData(
          id: m['id'] as String,
          name: m['canonical_name'] as String,
          unit: (m['unit'] as String?) ?? 'pcs',
          lastUnitPrice: (m['last_unit_price'] as num?)?.toInt() ?? 0,
          stockQty: double.tryParse('${m['stock_qty']}') ?? 0,
          minStock: m['min_stock'] != null
              ? double.tryParse('${m['min_stock']}')
              : null,
        );
      }).toList();
    } on ApiException catch (e) {
      if (e.statusCode == 404) return const [];
      rethrow;
    }
  }

  @override
  Future<void> adjustStock({
    required String itemMasterId,
    required double delta,
    String reason = 'adjust',
  }) async {
    await _api.post(
      '/stock/adjust',
      body: {
        'item_master_id': itemMasterId,
        'delta': delta,
        'reason': reason,
      },
    );
  }

  @override
  Future<void> updateStockMinThreshold({
    required String itemMasterId,
    required double minStock,
  }) async {
    await _api.patch(
      '/items/$itemMasterId',
      body: {'min_stock': minStock},
    );
  }
}


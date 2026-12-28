part of 'remote_repositories.dart';

class RemoteReceiptRepository implements ReceiptRepository {
  RemoteReceiptRepository(this._api, this._localStore);

  final BussnApiClient _api;
  final DemoLocalStore _localStore;

  @override
  Future<ReceiptOcrResult> scanReceipt({
    bool blurry = false,
    List<int>? imageBytes,
    String filename = 'receipt.jpg',
  }) async {
    if (imageBytes == null || imageBytes.isEmpty) {
      return DemoReceiptRepository(_localStore).scanReceipt(blurry: blurry);
    }
    final res = await _api.postMultipart(
      '/receipts/scan',
      fieldName: 'image',
      bytes: imageBytes,
      filename: filename,
    ) as Map<String, dynamic>;

    final ocr = res['ocr'] as Map<String, dynamic>? ?? const {};
    final flags = res['flags'] as Map<String, dynamic>? ?? const {};
    final yellow = (flags['kolom_kuning'] as List<dynamic>? ?? const [])
        .map((e) => e.toString())
        .toSet();
    final totalMismatch = (flags['total_mismatch'] as bool?) ?? false;
    final merchantObj = ocr['merchant'] as Map<String, dynamic>? ?? const {};
    final dateObj = ocr['date'] as Map<String, dynamic>? ?? const {};
    final totalObj = ocr['total'] as Map<String, dynamic>? ?? const {};
    final qualityObj = ocr['image_quality'] as Map<String, dynamic>? ?? const {};
    final rawItems = (ocr['items'] as List<dynamic>? ?? const []);

    final items = rawItems.map((raw) {
      final it = raw as Map<String, dynamic>;
      final nameObj = it['name'] as Map<String, dynamic>? ?? const {};
      final qtyObj = it['qty'] as Map<String, dynamic>? ?? const {};
      final subObj = it['subtotal'] as Map<String, dynamic>? ?? const {};
      final qtyVal = (qtyObj['value'] as num?)?.toString() ?? '1';
      final subVal = (subObj['value'] as num?)?.round() ?? 0;
      return ReceiptLine(
        (nameObj['value'] as String?) ?? 'Item',
        '${qtyVal}x',
        formatRupiah(subVal),
      );
    }).toList();

    final dupObj = res['duplicate'] as Map<String, dynamic>? ?? const {};

    return ReceiptOcrResult(
      storeName: (merchantObj['value'] as String?) ?? 'Toko / Pemasok',
      dateText: (dateObj['value'] as String?) ?? _todayIso(),
      totalAmount: (totalObj['value'] as num?)?.round() ?? 0,
      receiptCode: (res['receipt_id'] as String?) ?? 'SCAN',
      paymentMethod: 'Tunai / QRIS',
      items: items,
      storeRagu: yellow.contains('merchant'),
      dateRagu: yellow.contains('date'),
      totalRagu: yellow.contains('total') || totalMismatch,
      isBlurry: !(qualityObj['readable'] as bool? ?? true),
      duplicateLevel: (dupObj['level'] as String?) ?? 'none',
      similarReceiptId: dupObj['similar_receipt_id'] as String?,
    );
  }

  String _normalizeReceiptDate(String raw) {
    final trimmed = raw.trim();
    final parsed = DateTime.tryParse(trimmed);
    if (parsed != null) {
      final now = DateTime.now();
      final d = parsed.isAfter(now) ? now : parsed;
      return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    }
    return _todayIso();
  }

  double _parseItemQty(String raw) {
    final m = RegExp(r'(\d+(?:[.,]\d+)?)').firstMatch(raw);
    if (m == null) return 1.0;
    final v = double.tryParse(m.group(1)!.replaceAll(',', '.')) ?? 1.0;
    return v > 0 ? v : 1.0;
  }

  @override
  Future<ReceiptSaveOutcome> confirmAndSaveReceipt({
    String? receiptId,
    required String storeName,
    required String dateText,
    required int totalAmount,
    required String categoryCode,
    required String categoryName,
    required String tag,
    required List<ReceiptLine> items,
    bool forceDuplicate = false,
  }) async {
    final isServerUuid = receiptId != null &&
        RegExp(
          r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
        ).hasMatch(receiptId);

    if (isServerUuid) {
      final apiItems = items.map((line) {
        final qty = _parseItemQty(line.qty);
        final subtotal = parseRupiah(line.priceText);
        final unitPrice = qty > 0 ? (subtotal / qty).round() : subtotal;
        return {
          'name': line.name.trim().isEmpty ? 'Item' : line.name.trim(),
          'qty': qty,
          'unit_price': unitPrice,
          'subtotal': subtotal,
          'category_code': categoryCode,
        };
      }).toList();

      final confirmRes = await _api.post(
        '/receipts/$receiptId/confirm',
        body: {
          'merchant': storeName.trim().isEmpty ? 'Toko / Pemasok' : storeName.trim(),
          'date': _normalizeReceiptDate(dateText),
          'items': apiItems,
          'total': totalAmount,
          'force_duplicate': forceDuplicate,
          'category_code': categoryCode,
          'client_uuid': _newUuidV4(),
        },
      ) as Map<String, dynamic>;

      final txId = (confirmRes['transaction_id'] as String?) ?? receiptId;
      final tx = AppTransaction(
        id: txId,
        title: storeName,
        subtitle: 'Struk • $categoryName',
        dateText: 'Hari ini',
        amount: totalAmount,
        isIncome: false,
        categoryCode: categoryCode,
        tag: tag,
        sourceLabel: 'Struk',
        isToday: true,
      );
      return ReceiptSaveOutcome(
        transaction: tx,
        receipt: ReceiptSample(
          storeName: storeName,
          dateTimeText: dateText,
          receiptCode: receiptId.substring(0, 8).toUpperCase(),
          categoryTag: categoryName,
          items: items,
          totalText: formatRupiah(totalAmount),
          paymentMethod: 'Tunai',
        ),
        updatedStockNames: items.map((e) => e.name).toList(),
      );
    }

    final txRes = await _api.post(
      '/transactions',
      body: {
        'client_uuid': _newUuidV4(),
        'type': 'expense',
        'category_code': categoryCode,
        'amount': totalAmount,
        'occurred_on': _normalizeReceiptDate(dateText),
        'tag': tag,
        'source': 'receipt',
        'note': storeName,
      },
    ) as Map<String, dynamic>;
    final txMap = txRes['transaction'] as Map<String, dynamic>;
    final tx = AppTransaction(
      id: txMap['id'] as String,
      title: storeName,
      subtitle: 'Struk • $categoryName',
      dateText: 'Hari ini',
      amount: totalAmount,
      isIncome: false,
      categoryCode: categoryCode,
      tag: tag,
      sourceLabel: 'Struk',
      isToday: true,
    );
    return ReceiptSaveOutcome(
      transaction: tx,
      receipt: ReceiptSample(
        storeName: storeName,
        dateTimeText: dateText,
        receiptCode: tx.id.substring(0, 8).toUpperCase(),
        categoryTag: categoryName,
        items: items,
        totalText: formatRupiah(totalAmount),
        paymentMethod: 'Tunai',
      ),
      updatedStockNames: items.map((e) => e.name).toList(),
    );
  }
}


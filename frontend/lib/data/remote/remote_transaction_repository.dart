part of 'remote_repositories.dart';

class RemoteTransactionRepository implements TransactionRepository {
  RemoteTransactionRepository(this._api, this._localStore);

  final BussnApiClient _api;
  final DemoLocalStore _localStore;

  AppTransaction _fromApi(Map<String, dynamic> m) {
    final type = (m['type'] as String?) ?? 'expense';
    final isIncome = type == 'sale' || type == 'capital_in';
    final occ = (m['occurred_on'] as String?) ?? _todayIso();
    final cat = (m['category_code'] as String?) ?? (isIncome ? 'penjualan' : 'lainnya');
    final catLabel = isIncome
        ? 'Penjualan'
        : BussnDummy.expenseCategories
            .where((c) => c.code == cat)
            .map((c) => c.name)
            .firstOrNull ??
            cat;
    final note = (m['note'] as String?) ?? '';
    return AppTransaction(
      id: m['id'] as String,
      title: note.isNotEmpty ? note : (isIncome ? 'Penjualan' : 'Pengeluaran ($catLabel)'),
      subtitle: '$catLabel • ${m['source'] ?? 'manual'} • $occ',
      dateText: occ == _todayIso() ? 'Hari ini' : occ,
      amount: (m['amount'] as num).toInt(),
      isIncome: isIncome,
      categoryCode: cat,
      tag: (m['tag'] as String?) ?? 'usaha',
      sourceLabel: (m['source'] as String?) ?? 'manual',
      isToday: occ == _todayIso(),
      occurredOn: DateTime.tryParse(occ),
    );
  }

  @override
  Future<List<AppTransaction>> getTransactions() async {
    if (!await _api.hasToken()) return _localStore.transactions;
    await OfflineSyncQueue.instance.flush(_api);
    final pendingLocal = await OfflineSyncQueue.instance.pendingLocalTransactions;
    try {
      final res = await _api.get('/transactions', query: {'limit': '100'})
          as Map<String, dynamic>;
      final items = (res['items'] as List<dynamic>? ?? const [])
          .map((e) => _fromApi(e as Map<String, dynamic>))
          .toList();
      final merged = [...pendingLocal, ...items];
      _localStore.transactions = merged;
      await _localStore.persist();
      return merged;
    } on ApiException catch (e) {
      if (e.statusCode == 404) return pendingLocal;
      rethrow;
    } catch (e) {
      if (OfflineSyncQueue.isNetworkError(e)) {
        return [...pendingLocal, ..._localStore.transactions];
      }
      rethrow;
    }
  }

  @override
  Future<AppTransaction> addTransaction(AppTransaction tx) async {
    final d = tx.occurredOn ?? DateTime.tryParse(tx.dateText);
    final occurredOnIso = d != null
        ? '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}'
        : _todayIso();
    final cu = _newUuidV4();
    final payload = {
      'type': tx.isIncome ? 'sale' : 'expense',
      if (!tx.isIncome) 'category_code': tx.categoryCode,
      'amount': tx.amount,
      'occurred_on': occurredOnIso,
      'tag': tx.tag,
      'source': 'manual',
      'note': tx.title,
    };
    try {
      final res = await _api.post(
        '/transactions',
        body: {'client_uuid': cu, ...payload},
      ) as Map<String, dynamic>;
      return _fromApi(res['transaction'] as Map<String, dynamic>);
    } catch (e) {
      if (OfflineSyncQueue.isNetworkError(e)) {
        final optimistic = tx.copyWith(
          dateText: occurredOnIso == _todayIso() ? 'Hari ini' : occurredOnIso,
          subtitle: '${tx.subtitle} • Antrean offline',
        );
        await OfflineSyncQueue.instance.enqueueCreate(
          clientUuid: cu,
          payload: payload,
          optimisticTx: AppTransaction(
            id: cu,
            title: optimistic.title,
            subtitle: optimistic.subtitle,
            dateText: optimistic.dateText,
            amount: optimistic.amount,
            isIncome: optimistic.isIncome,
            categoryCode: optimistic.categoryCode,
            tag: optimistic.tag,
            sourceLabel: 'Offline',
            isToday: occurredOnIso == _todayIso(),
            occurredOn: d,
          ),
        );
        return optimistic;
      }
      rethrow;
    }
  }

  @override
  Future<AppTransaction> quickSale({
    required int amount,
    String? productId,
    double qty = 1,
    String paymentMethod = 'QRIS',
    String? label,
  }) async {
    final hasProduct = productId != null &&
        RegExp(
          r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
        ).hasMatch(productId);
    final cu = _newUuidV4();
    try {
      final res = await _api.post(
        '/sales/quick',
        body: {
          'client_uuid': cu,
          'amount': amount,
          if (hasProduct)
            'items': [
              {'product_id': productId, 'qty': qty},
            ],
        },
      ) as Map<String, dynamic>;
      final tx = _fromApi(res['transaction'] as Map<String, dynamic>);
      return label != null && label.isNotEmpty
          ? tx.copyWith(
              title: label,
              subtitle: 'Penjualan Cepat • $paymentMethod',
            )
          : tx;
    } catch (e) {
      if (OfflineSyncQueue.isNetworkError(e)) {
        final today = _todayIso();
        final optimistic = AppTransaction(
          id: cu,
          title: label ?? 'Penjualan Cepat',
          subtitle: 'Penjualan Cepat • $paymentMethod • Antrean offline',
          dateText: 'Hari ini',
          amount: amount,
          isIncome: true,
          categoryCode: 'penjualan',
          tag: 'usaha',
          sourceLabel: 'Offline',
          isToday: true,
          occurredOn: DateTime.now(),
        );
        await OfflineSyncQueue.instance.enqueueCreate(
          clientUuid: cu,
          payload: {
            'type': 'sale',
            'amount': amount,
            'occurred_on': today,
            'tag': 'usaha',
            'source': 'quick_sale',
            'note': optimistic.title,
          },
          optimisticTx: optimistic,
        );
        return optimistic;
      }
      rethrow;
    }
  }

  @override
  Future<AppTransaction> updateTransaction(AppTransaction tx) async {
    final res = await _api.patch(
      '/transactions/${tx.id}',
      body: {
        'amount': tx.amount,
        'tag': tx.tag,
        'note': tx.title,
      },
    ) as Map<String, dynamic>;
    return _fromApi(res['transaction'] as Map<String, dynamic>);
  }

  @override
  Future<void> deleteTransaction(String id) async {
    try {
      await _api.delete('/transactions/$id');
    } catch (e) {
      if (OfflineSyncQueue.isNetworkError(e)) {
        await OfflineSyncQueue.instance.enqueueDelete(clientUuid: id);
        return;
      }
      rethrow;
    }
  }

  @override
  Future<void> restoreTransaction(AppTransaction tx, int index) async {
    await addTransaction(tx);
  }

  @override
  Future<int> bulkUpdateTag(Set<String> ids, String tag) async {
    final res = await _api.post(
      '/transactions/bulk-tag',
      body: {'ids': ids.toList(), 'tag': tag},
    ) as Map<String, dynamic>;
    return (res['updated'] as num).toInt();
  }

  @override
  Future<int> getTodaySalesTotal() async {
    final today = _todayIso();
    final txs = await getTransactions();
    return txs
        .where(
          (t) =>
              t.isIncome &&
              t.tag != 'pribadi' &&
              (t.isToday ||
                  t.dateText == 'Hari ini' ||
                  t.subtitle.contains(today)),
        )
        .fold<int>(0, (sum, t) => sum + t.amount);
  }

  @override
  Future<DailyRecapSummary> previewDailyRecap(int enteredTotal) async {
    final recorded = await getTodaySalesTotal();
    return DailyRecapSummary(
      recordedToday: recorded,
      diffToAdd: enteredTotal > recorded ? enteredTotal - recorded : 0,
    );
  }

  @override
  Future<AppTransaction> saveDailyRecap({
    required int enteredTotal,
    required String dayLabel,
    required String channel,
    required String note,
  }) async {
    final res = await _api.post(
      '/sales/daily-recap',
      body: {'recap_date': _todayIso(), 'total': enteredTotal},
    ) as Map<String, dynamic>;
    final added = (res['added_amount'] as num).toInt();
    return AppTransaction(
      id: (res['transaction_id'] as String?) ?? _newUuidV4(),
      title: 'Rekap Penjualan Harian ($channel)',
      subtitle: note.isEmpty ? dayLabel : note,
      dateText: 'Hari ini',
      amount: added,
      isIncome: true,
      categoryCode: 'penjualan',
      tag: 'usaha',
      sourceLabel: 'daily_recap',
      isToday: true,
    );
  }

  @override
  Future<List<CsvRowSample>> previewCsvImport() =>
      DemoTransactionRepository(_localStore).previewCsvImport();

  @override
  Future<int> commitCsvImport() =>
      DemoTransactionRepository(_localStore).commitCsvImport();

  @override
  Future<CsvImportPreviewData> uploadBankCsv({
    required List<int> bytes,
    required String filename,
  }) async {
    final res = await _api.postMultipart(
      '/imports/bank-csv',
      fieldName: 'file',
      bytes: bytes,
      filename: filename,
    ) as Map<String, dynamic>;

    final summary = res['summary'] as Map<String, dynamic>? ?? const {};
    final rawRows = (res['rows_preview'] as List<dynamic>? ?? const []);
    final rowIds = <String>[];
    final rows = <CsvRowSample>[];

    for (final raw in rawRows) {
      final m = raw as Map<String, dynamic>;
      rowIds.add(m['id'] as String);
      final ms = (m['match_status'] as String?) ?? 'belum_tercatat';
      final status = switch (ms) {
        'cocok' => CsvRowStatus.cocok,
        'duplikat' => CsvRowStatus.duplikat,
        _ => CsvRowStatus.belumTercatat,
      };
      final isCredit = m['direction'] == 'kredit';
      final amt = (m['amount'] as num?)?.toInt() ?? 0;
      rows.add(
        CsvRowSample(
          dateText: (m['occurred_on'] as String?) ?? '',
          description: (m['description'] as String?) ?? '-',
          amountText: formatRupiah(amt, signed: true, isIncome: isCredit),
          isCredit: isCredit,
          status: status,
        ),
      );
    }

    return CsvImportPreviewData(
      importId: res['import_id'] as String,
      fileName: filename,
      rowIds: rowIds,
      rows: rows,
      cocokCount: (summary['cocok'] as num?)?.toInt() ?? 0,
      belumTercatatCount: (summary['belum_tercatat'] as num?)?.toInt() ?? 0,
      duplikatCount: (summary['duplikat'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  Future<int> commitBankCsv({
    required String importId,
    required List<String> rowIdsToCreate,
  }) async {
    final res = await _api.post(
      '/imports/$importId/commit',
      body: {
        'decisions': [
          for (final id in rowIdsToCreate)
            {
              'row_id': id,
              'action': 'create',
              'tag': 'belum_ditag',
            },
        ],
      },
    ) as Map<String, dynamic>;
    return (res['created'] as num?)?.toInt() ?? 0;
  }
}


import 'package:bussnapp/data/demo/demo_local_store.dart';
import 'package:bussnapp/data/demo/demo_repositories.dart';
import 'package:bussnapp/data/dummy.dart';
import 'package:bussnapp/domain/models/app_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('Data tersimpan lokal (JSON SharedPreferences) & Reset data demo bekerja',
      () async {
    final store1 = DemoLocalStore();
    await store1.hydrate();
    final txRepo1 = DemoTransactionRepository(store1);
    final authRepo1 = DemoAuthProfileRepository(store1);

    // Tambah penjualan Rp50.000 & ubah skenario ke Bulan 3 + matikan izin AI
    await txRepo1.addTransaction(
      const AppTransaction(
        id: 'tx_test_1',
        title: 'Penjualan Test Persistensi',
        subtitle: 'Penjualan Cepat • QRIS',
        dateText: 'Hari ini',
        amount: 50000,
        isIncome: true,
        categoryCode: 'penjualan',
        tag: 'usaha',
        sourceLabel: 'Penjualan Cepat',
        isToday: true,
      ),
    );
    await authRepo1.setScenario(DemoScenario.bulan3);
    await authRepo1.setAiConsent(false);

    // Simulasikan aplikasi ditutup dan dibuka kembali dengan store baru
    final store2 = DemoLocalStore();
    await store2.hydrate();
    final txRepo2 = DemoTransactionRepository(store2);
    final authRepo2 = DemoAuthProfileRepository(store2);

    final txs = await txRepo2.getTransactions();
    final prefs = await authRepo2.loadPreferences();
    expect(txs.any((t) => t.id == 'tx_test_1'), isTrue);
    expect(prefs.scenario, DemoScenario.bulan3);
    expect(prefs.aiConsentEnabled, isFalse);

    // Reset data demo mengembalikan ke kondisi awal
    await authRepo2.resetDemoData();
    final txsAfterReset = await txRepo2.getTransactions();
    final prefsAfterReset = await authRepo2.loadPreferences();
    expect(txsAfterReset.any((t) => t.id == 'tx_test_1'), isFalse);
    expect(prefsAfterReset.scenario, DemoScenario.minggu3);
    expect(prefsAfterReset.aiConsentEnabled, isTrue);
  });

  test('Scan & konfirmasi struk menambah transaksi pengeluaran sekaligus menambah stok bahan',
      () async {
    final store = DemoLocalStore();
    await store.hydrate();
    final receiptRepo = DemoReceiptRepository(store);
    final catRepo = DemoCatalogStockRepository(store);
    final txRepo = DemoTransactionRepository(store);

    final stockBefore = await catRepo.getStockItems();
    final susuBefore =
        stockBefore.firstWhere((s) => s.name.contains('Susu UHT')).quantity;
    final txCountBefore = (await txRepo.getTransactions()).length;

    final ocr = await receiptRepo.scanReceipt();
    final outcome = await receiptRepo.confirmAndSaveReceipt(
      storeName: ocr.storeName,
      dateText: ocr.dateText,
      totalAmount: ocr.totalAmount,
      categoryCode: 'bahan_baku',
      categoryName: 'Bahan Baku',
      tag: 'usaha',
      items: ocr.items,
    );

    final stockAfter = await catRepo.getStockItems();
    final susuAfter =
        stockAfter.firstWhere((s) => s.name.contains('Susu UHT')).quantity;
    final txCountAfter = (await txRepo.getTransactions()).length;

    expect(txCountAfter, txCountBefore + 1);
    expect(susuAfter, greaterThan(susuBefore));
    expect(outcome.updatedStockNames, isNotEmpty);
  });

  test('3 skenario tetap menghasilkan skor 48 / 72 / 84 & tambah/ubah/hapus produk + aksi bekerja',
      () async {
    final store = DemoLocalStore();
    await store.hydrate();
    final diagRepo = DemoDiagnosisRepository(store);
    final catRepo = DemoCatalogStockRepository(store);
    final repRepo = DemoReportRepository(store);
    final txRepo = DemoTransactionRepository(store);

    final d1 = await diagRepo.getDiagnosis(DemoScenario.hariPertama);
    final d2 = await diagRepo.getDiagnosis(DemoScenario.minggu3);
    final d3 = await diagRepo.getDiagnosis(DemoScenario.bulan3);
    expect(d1.score, 48);
    expect(d2.score, 72);
    expect(d3.score, 84);
    expect(d1.growthUnlocked, isFalse);
    expect(d3.growthUnlocked, isTrue);

    // Tambah, ubah, hapus produk
    final created = await catRepo.saveProduct(
      const ProductItemData(
        id: 'prd_new_1',
        name: 'Kopi Tubruk Gula Aren',
        category: 'Minuman Kopi',
        sellPrice: 12000,
        packagingCost: 1000,
        ingredients: [
          RecipeIngredientData(name: 'Kopi Robusta', qty: '15', unit: 'gr', costEstimate: 2500),
        ],
      ),
    );
    expect((await catRepo.getProductById(created.id))?.name, 'Kopi Tubruk Gula Aren');
    await catRepo.deleteProduct(created.id);
    expect(await catRepo.getProductById(created.id), isNull);

    // Tambah langkah dari masalah & ubah status ke Selesai
    final addedAction =
        await diagRepo.addActionFromProblem(BussnDummy.homeTopProblems.first);
    final completed =
        await diagRepo.updateActionStatus(addedAction.id, ActionStatus.selesai);
    expect(completed.status, ActionStatus.selesai);

    // Penjualan baru langsung memperbarui laporan Des 2026
    final repBefore = await repRepo.getReport('des2026');
    await txRepo.addTransaction(
      const AppTransaction(
        id: 'tx_rev_bump',
        title: 'Pesanan Katering Kantor',
        subtitle: 'Penjualan Cepat • Transfer',
        dateText: 'Hari ini',
        amount: 1000000,
        isIncome: true,
        categoryCode: 'penjualan',
        tag: 'usaha',
        sourceLabel: 'Penjualan Cepat',
        isToday: true,
      ),
    );
    final repAfter = await repRepo.getReport('des2026');
    expect(
      parseRupiah(repAfter.netProfitText),
      parseRupiah(repBefore.netProfitText) + 1000000,
    );
  });
}

import '../../data/dummy.dart';
import '../models/app_models.dart';

/// Antarmuka repository pemindaian struk (OCR) dan konfirmasi struk.
abstract interface class ReceiptRepository {
  Future<ReceiptOcrResult> scanReceipt({
    bool blurry = false,
    List<int>? imageBytes,
    String filename = 'receipt.jpg',
  });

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
  });
}

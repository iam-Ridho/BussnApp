import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../data/dummy.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';
import '../widgets/bussn_background.dart';
import '../widgets/bussn_button.dart';
import '../widgets/bussn_chip.dart';
import '../widgets/error_banner_card.dart';
import '../widgets/receipt_card.dart';
import '../widgets/yellow_field.dart';

/// Layar Konfirmasi Struk hasil baca OCR tiruan (TASK_3.md langkah 2 & 3).
/// Memakai ulang YellowField, TagChip, BussnChip, BussnButton, ErrorBannerCard,
/// ReceiptCard, dan SaveSuccessReceiptBanner dari Task 1.
class ReceiptConfirmScreen extends StatefulWidget {
  const ReceiptConfirmScreen({super.key});

  @override
  State<ReceiptConfirmScreen> createState() => _ReceiptConfirmScreenState();
}

class _ReceiptConfirmScreenState extends State<ReceiptConfirmScreen> {
  // 2 kolom berstatus ragu sesuai TASK_3.md ("Simpan (2 perlu dicek)")
  YellowFieldStatus _storeStatus = YellowFieldStatus.ok;
  YellowFieldStatus _dateStatus = YellowFieldStatus.ragu;
  YellowFieldStatus _totalStatus = YellowFieldStatus.ragu;

  String _selectedCategory = BussnDummy.expenseCategories.first.name;
  TransactionTag _selectedTag = TransactionTag.usaha;

  bool _simulateDuplicate = false;
  bool _isSaved = false;
  int _saveReplayKey = 0;

  int get _raguCount {
    int count = 0;
    if (_storeStatus == YellowFieldStatus.ragu) count++;
    if (_dateStatus == YellowFieldStatus.ragu) count++;
    if (_totalStatus == YellowFieldStatus.ragu) count++;
    return count;
  }

  String get _saveButtonLabel {
    if (_raguCount > 0) return 'Simpan ($_raguCount perlu dicek)';
    return 'Simpan Struk';
  }

  Future<void> _handleSaveTap() async {
    // 1. Jika masih ada kolom ragu, ingatkan dulu (PRD 6.4)
    if (_raguCount > 0) {
      final proceed = await _showUncheckedWarningDialog(_raguCount);
      if (proceed != true || !mounted) return;
    }

    // 2. Jika mode struk dobel aktif, tampilkan Dialog Struk Dobel (PRD B1-03)
    if (_simulateDuplicate) {
      final forceSave = await _showDuplicateReceiptDialog();
      if (forceSave != true || !mounted) return;
    }

    _completeSave();
  }

  void _completeSave() {
    BussnMotion.lightHaptic();
    setState(() {
      _isSaved = true;
      _saveReplayKey++;
    });
  }

  Future<bool?> _showUncheckedWarningDialog(int count) {
    return showDialog<bool>(
      context: context,
      builder: (dialogCtx) {
        return Dialog(
          backgroundColor: BussnColors.bgWarm,
          shape: RoundedRectangleBorder(borderRadius: BussnRadius.cardAll),
          child: Padding(
            padding: const EdgeInsets.all(BussnSpacing.page),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: BussnColors.yellowFieldBg,
                        borderRadius: BussnRadius.chipAll,
                        border: Border.all(
                          color: BussnColors.yellowFieldBorder,
                        ),
                      ),
                      child: const Icon(
                        Icons.warning_amber_rounded,
                        size: 20,
                        color: BussnColors.yellowFieldText,
                      ),
                    ),
                    const SizedBox(width: BussnSpacing.md),
                    Expanded(
                      child: Text(
                        '$count kolom belum dicek',
                        style: BussnTypography.title16,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: BussnSpacing.md),
                Text(
                  'Masih ada kolom kuning hasil baca struk yang belum kamu pastikan. Tetap simpan sekarang?',
                  style: BussnTypography.body14.copyWith(
                    color: BussnColors.textMuted,
                  ),
                ),
                const SizedBox(height: BussnSpacing.lg),
                BussnButton(
                  label: 'Cek ulang dulu',
                  onPressed: () => Navigator.of(dialogCtx).pop(false),
                ),
                const SizedBox(height: BussnSpacing.sm),
                BussnButton(
                  label: 'Tetap simpan',
                  variant: BussnButtonVariant.secondaryCream,
                  onPressed: () => Navigator.of(dialogCtx).pop(true),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Dialog Struk Dobel (PRD B1-03): menampilkan struk mirip, "Batalkan" default.
  Future<bool?> _showDuplicateReceiptDialog() {
    final existing = BussnDummy.duplicateReceiptExisting;
    return showDialog<bool>(
      context: context,
      builder: (dialogCtx) {
        return Dialog(
          backgroundColor: BussnColors.bgWarm,
          shape: RoundedRectangleBorder(borderRadius: BussnRadius.cardAll),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(BussnSpacing.page),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ErrorBannerCard(
                  title: 'Struk ini mirip catatan lama',
                  message: existing.reason,
                  emphasisText: 'Supaya pengeluaranmu tidak tercatat dua kali.',
                ),
                const SizedBox(height: BussnSpacing.md),
                Text(
                  'Struk yang sudah tersimpan',
                  style: BussnTypography.caption12.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: BussnSpacing.xs),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(BussnSpacing.md),
                  decoration: BoxDecoration(
                    color: BussnColors.surface,
                    borderRadius: BussnRadius.inputAll,
                    border: Border.all(color: BussnColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        existing.storeName,
                        style: BussnTypography.body14Medium,
                      ),
                      const SizedBox(height: 2),
                      Text(existing.dateText, style: BussnTypography.caption12),
                      const SizedBox(height: BussnSpacing.sm),
                      SizedBox(
                        width: double.infinity,
                        child: Wrap(
                          spacing: BussnSpacing.sm,
                          runSpacing: BussnSpacing.xs,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              existing.receiptCode,
                              style: BussnTypography.tabular(
                                BussnTypography.caption12,
                              ),
                            ),
                            Text(
                              existing.totalText,
                              style: BussnTypography.tabular(
                                BussnTypography.title16,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: BussnSpacing.lg),
                // Batalkan sebagai default (PRD B1-03)
                BussnButton(
                  label: 'Batalkan',
                  variant: BussnButtonVariant.secondaryDark,
                  onPressed: () => Navigator.of(dialogCtx).pop(false),
                ),
                const SizedBox(height: BussnSpacing.sm),
                BussnButton(
                  label: 'Tetap simpan',
                  variant: BussnButtonVariant.outline,
                  onPressed: () => Navigator.of(dialogCtx).pop(true),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final sample = BussnDummy.receiptSample;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: Text(_isSaved ? 'Struk Tersimpan' : 'Konfirmasi Struk'),
      ),
      body: BussnWarmCanvas(
        child: _isSaved ? _buildSuccessView(sample) : _buildConfirmForm(sample),
      ),
    );
  }

  Widget _buildConfirmForm(ReceiptSample sample) {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(
              BussnSpacing.page,
              BussnSpacing.lg,
              BussnSpacing.page,
              BussnSpacing.xl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Status ringkas hasil baca OCR + pengalih uji struk dobel
                Wrap(
                  spacing: BussnSpacing.sm,
                  runSpacing: BussnSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: BussnSpacing.md,
                        vertical: BussnSpacing.xs + 2,
                      ),
                      decoration: BoxDecoration(
                        color: _raguCount > 0
                            ? BussnColors.yellowFieldBg
                            : BussnColors.scoreGreenBg,
                        borderRadius: BussnRadius.pillAll,
                        border: Border.all(
                          color: _raguCount > 0
                              ? BussnColors.yellowFieldBorder
                              : BussnColors.scoreGreen,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _raguCount > 0
                                ? Icons.warning_amber_rounded
                                : Icons.check_circle_rounded,
                            size: 16,
                            color: _raguCount > 0
                                ? BussnColors.yellowFieldText
                                : BussnColors.scoreGreenText,
                          ),
                          const SizedBox(width: BussnSpacing.xs),
                          Flexible(
                            child: Text(
                              _raguCount > 0
                                  ? '$_raguCount kolom kuning perlu dicek'
                                  : 'Semua kolom sudah dicek',
                              style: BussnTypography.caption12.copyWith(
                                color: _raguCount > 0
                                    ? BussnColors.yellowFieldText
                                    : BussnColors.scoreGreenText,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    BussnChip(
                      label: _simulateDuplicate
                          ? 'Struk dobel: Aktif'
                          : 'Uji struk dobel',
                      icon: Icons.copy_all_rounded,
                      selected: _simulateDuplicate,
                      onTap: () => setState(
                        () => _simulateDuplicate = !_simulateDuplicate,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: BussnSpacing.md),

                // Form hasil baca OCR memakai YellowField dari Task 1
                Container(
                  padding: const EdgeInsets.all(BussnSpacing.lg),
                  decoration: BoxDecoration(
                    color: BussnColors.surfaceCard,
                    borderRadius: BussnRadius.cardAll,
                    border: Border.all(color: BussnColors.border),
                    boxShadow: BussnShadows.card,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      YellowField(
                        label: 'Nama toko',
                        initialValue: sample.storeName,
                        status: _storeStatus,
                        onStatusChanged: (s) =>
                            setState(() => _storeStatus = s),
                      ),
                      const SizedBox(height: BussnSpacing.lg),
                      YellowField(
                        label: 'Tanggal belanja',
                        initialValue: '23 Desember 2026',
                        status: _dateStatus,
                        helperRagu:
                            'Tanggal di foto agak terlipat. Pastikan sudah sesuai.',
                        onStatusChanged: (s) =>
                            setState(() => _dateStatus = s),
                      ),
                      const SizedBox(height: BussnSpacing.lg),
                      YellowField(
                        label: 'Total belanja',
                        initialValue: sample.totalText,
                        status: _totalStatus,
                        helperRagu:
                            'Angka total kurang tajam. Cek ulang dengan struk aslinya.',
                        onStatusChanged: (s) =>
                            setState(() => _totalStatus = s),
                      ),
                      const SizedBox(height: BussnSpacing.lg),
                      const Divider(),
                      const SizedBox(height: BussnSpacing.md),

                      // Kategori usulan
                      Text(
                        'Kategori pengeluaran',
                        style: BussnTypography.body14Medium,
                      ),
                      const SizedBox(height: BussnSpacing.sm),
                      Wrap(
                        spacing: BussnSpacing.sm,
                        runSpacing: BussnSpacing.xs,
                        children: [
                          for (final cat
                              in BussnDummy.expenseCategories.take(5))
                            BussnChip(
                              label: cat.name,
                              icon: cat.icon,
                              selected: _selectedCategory == cat.name,
                              onTap: () => setState(
                                () => _selectedCategory = cat.name,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: BussnSpacing.md),

                      // Tag transaksi memakai TagChip Task 1
                      Text('Tag transaksi', style: BussnTypography.body14Medium),
                      const SizedBox(height: BussnSpacing.xs),
                      Wrap(
                        spacing: BussnSpacing.sm,
                        runSpacing: BussnSpacing.xs,
                        children: [
                          TagChip(
                            tag: TransactionTag.usaha,
                            selected: _selectedTag == TransactionTag.usaha,
                            onTap: () => setState(
                              () => _selectedTag = TransactionTag.usaha,
                            ),
                          ),
                          TagChip(
                            tag: TransactionTag.pribadi,
                            selected: _selectedTag == TransactionTag.pribadi,
                            onTap: () => setState(
                              () => _selectedTag = TransactionTag.pribadi,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: BussnSpacing.lg),

                // Ringkasan barang terbaca dari struk (statis dari dummy.dart)
                Text('Item terbaca dari struk', style: BussnTypography.title16),
                const SizedBox(height: BussnSpacing.sm),
                Container(
                  padding: const EdgeInsets.all(BussnSpacing.lg),
                  decoration: BoxDecoration(
                    color: BussnColors.surface,
                    borderRadius: BussnRadius.tileAll,
                    border: Border.all(color: BussnColors.border),
                  ),
                  child: Column(
                    children: [
                      for (int i = 0; i < sample.items.length; i++) ...[
                        if (i > 0)
                          const Padding(
                            padding: EdgeInsets.symmetric(
                              vertical: BussnSpacing.sm,
                            ),
                            child: Divider(),
                          ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: 34,
                              child: Text(
                                sample.items[i].qty,
                                style: BussnTypography.tabular(
                                  BussnTypography.body14Medium.copyWith(
                                    color: BussnColors.textMuted,
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                sample.items[i].name,
                                style: BussnTypography.body14,
                              ),
                            ),
                            const SizedBox(width: BussnSpacing.sm),
                            Text(
                              sample.items[i].priceText,
                              style: BussnTypography.tabular(
                                BussnTypography.body14Medium,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // Bilah tombol simpan bawah
        Container(
          padding: EdgeInsets.fromLTRB(
            BussnSpacing.page,
            BussnSpacing.md,
            BussnSpacing.page,
            MediaQuery.paddingOf(context).bottom + BussnSpacing.md,
          ),
          decoration: const BoxDecoration(
            color: BussnColors.bg,
            border: Border(top: BorderSide(color: BussnColors.border)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              BussnButton(
                label: _saveButtonLabel,
                leadingIcon: Icons.check_circle_outline_rounded,
                onPressed: _handleSaveTap,
              ),
              const SizedBox(height: BussnSpacing.sm),
              BussnButton(
                label: 'Coba dialog struk dobel',
                variant: BussnButtonVariant.secondaryCream,
                leadingIcon: Icons.copy_all_rounded,
                onPressed: () async {
                  final forceSave = await _showDuplicateReceiptDialog();
                  if (forceSave == true && mounted) {
                    _completeSave();
                  }
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Keadaan berhasil simpan memakai SaveSuccessReceiptBanner (600 ms: centang + struk meluncur).
  Widget _buildSuccessView(ReceiptSample sample) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        BussnSpacing.page,
        BussnSpacing.lg,
        BussnSpacing.page,
        BussnSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SaveSuccessReceiptBanner(
            receipt: sample,
            replayKey: _saveReplayKey,
          ),
          const SizedBox(height: BussnSpacing.xl),
          BussnButton(
            label: 'Kembali ke Beranda',
            leadingIcon: Icons.home_outlined,
            onPressed: () => context.go('/beranda'),
          ),
          const SizedBox(height: BussnSpacing.md),
          BussnButton(
            label: 'Foto struk lagi',
            variant: BussnButtonVariant.secondaryCream,
            leadingIcon: Icons.document_scanner_rounded,
            onPressed: () => context.go('/catat/scan'),
          ),
        ],
      ),
    );
  }
}

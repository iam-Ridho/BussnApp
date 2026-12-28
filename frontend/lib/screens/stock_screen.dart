import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../data/dummy.dart';
import '../data/remote/api_client.dart';
import '../domain/models/app_models.dart';
import '../state/app_providers.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';
import '../widgets/bussn_background.dart';
import '../widgets/bussn_button.dart';
import '../widgets/bussn_chip.dart';
import '../widgets/bussn_illustration.dart';
import '../widgets/empty_state.dart';
import '../widgets/hairline_group.dart';

/// Layar Daftar Stok Bahan Baku:
/// 1 OrganicAmberCard ringkasan bahan menipis (art boxes), diikuti daftar seluruh bahan
/// dalam satu HairlineGroup rapi dengan bar level tipis + pil status.
class StockScreen extends ConsumerStatefulWidget {
  const StockScreen({super.key});

  @override
  ConsumerState<StockScreen> createState() => _StockScreenState();
}

class _StockScreenState extends ConsumerState<StockScreen> {
  String _filter = 'Semua';
  bool _previewEmpty = false;

  static const _filters = ['Semua', 'Stok tipis', 'Aman'];

  List<StockItemData> _filterItems(List<StockItemData> all) {
    if (_previewEmpty) return const [];
    return all.where((item) {
      switch (_filter) {
        case 'Stok tipis':
          return item.status == StockLevelStatus.tipis ||
              item.status == StockLevelStatus.minus;
        case 'Aman':
          return item.status == StockLevelStatus.aman;
        default:
          return true;
      }
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final allItems = ref.watch(bussnAppProvider.select((s) => s.stockItems));
    final items = _filterItems(allItems);
    final warningCount = allItems
        .where((i) =>
            i.status == StockLevelStatus.tipis ||
            i.status == StockLevelStatus.minus)
        .length;

    return Scaffold(
      appBar: AppBar(title: const Text('Stok Bahan Baku')),
      body: BussnWarmCanvas(
        rays: BussnRays.topRight,
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(
                BussnSpacing.page,
                BussnSpacing.sm + 2,
                BussnSpacing.page,
                BussnSpacing.md,
              ),
              decoration: const BoxDecoration(
                color: BussnColors.surfaceNav,
                border: Border(bottom: BorderSide(color: BussnColors.hairline)),
              ),
              child: Wrap(
                spacing: BussnSpacing.sm,
                runSpacing: BussnSpacing.xs,
                children: [
                  for (final f in _filters)
                    BussnChip(
                      label: f,
                      selected: !_previewEmpty && _filter == f,
                      onTap: () => setState(() {
                        _previewEmpty = false;
                        _filter = f;
                      }),
                    ),
                  if (useDemoMode)
                    BussnChip(
                      label: _previewEmpty ? 'Tampilkan isi' : 'Cek kosong',
                      icon: Icons.inbox_outlined,
                      selected: _previewEmpty,
                      onTap: () =>
                          setState(() => _previewEmpty = !_previewEmpty),
                    ),
                ],
              ),
            ),

            Expanded(
              child: items.isEmpty
                  ? SingleChildScrollView(
                      padding: const EdgeInsets.all(BussnSpacing.page),
                      child: EmptyState(
                        art: BussnArt.boxes,
                        title: 'Belum ada stok bahan tercatat',
                        message:
                            'Stok bahan baku bertambah otomatis setiap kali kamu memfoto struk belanja bahan.',
                        actionLabel: 'Foto struk belanja pertama',
                        onAction: () => context.push('/catat/scan'),
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(
                        BussnSpacing.page,
                        BussnSpacing.lg,
                        BussnSpacing.page,
                        BussnSpacing.xl,
                      ),
                      children: [
                        // Hanya 1 OrganicAmberCard ringkas agar item pertama langsung tampak di atas lipatan
                        if (warningCount > 0) ...[
                          BussnStaggeredEnter(
                            index: 0,
                            child: BussnPressable(
                              onTap: () => context.push('/catat/scan'),
                              semanticLabel: 'Foto struk belanja bahan',
                              child: OrganicAmberCard(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: BussnSpacing.lg,
                                  vertical: BussnSpacing.md,
                                ),
                                child: Row(
                                  children: [
                                    const BussnIllustration(
                                      art: BussnArt.boxes,
                                      size: 46,
                                    ),
                                    const SizedBox(width: BussnSpacing.md),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '$warningCount bahan perlu restok',
                                            style: BussnTypography.title16
                                                .copyWith(
                                              color: BussnColors.textPrimary,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          Text(
                                            'Ketuk untuk foto struk belanja bahan',
                                            style: BussnTypography.caption12
                                                .copyWith(
                                              color: BussnColors.textPrimary
                                                  .withValues(alpha: 0.85),
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Icon(
                                      Icons.document_scanner_rounded,
                                      color: BussnColors.textPrimary,
                                      size: 22,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: BussnSpacing.md),
                        ],

                        Text(
                          'Daftar persediaan (${items.length})',
                          style: BussnTypography.title16,
                        ),
                        const SizedBox(height: BussnSpacing.sm + 2),

                        // Seluruh item stok dalam satu HairlineGroup dengan bar level tipis
                        HairlineGroup(
                          children: [
                            for (final item in items)
                              _StockLedgerRow(
                                item: item,
                                onAdjust: () => _openAdjustSheet(item),
                              ),
                          ],
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openAdjustSheet(StockItemData item) async {
    BussnMotion.lightHaptic();
    bool isAdd = true;
    String reason = 'adjust';
    final deltaCtrl = TextEditingController(text: '1');
    final minCtrl = TextEditingController(
      text: item.minThreshold == item.minThreshold.roundToDouble()
          ? item.minThreshold.toInt().toString()
          : item.minThreshold.toString(),
    );
    String? errMsg;
    bool saving = false;

    const reasons = [
      ('adjust', 'Penyesuaian'),
      ('opening', 'Stok Awal'),
      ('purchase', 'Pembelian'),
      ('sale', 'Pemakaian'),
    ];

    await showBussnSheet<void>(
      context: context,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(ctx).bottom,
              ),
              child: Container(
                decoration: BoxDecoration(
                  color: BussnColors.bgWarm,
                  borderRadius: BussnRadius.sheetTop,
                ),
                padding: const EdgeInsets.fromLTRB(
                  BussnSpacing.page,
                  BussnSpacing.md,
                  BussnSpacing.page,
                  BussnSpacing.xl,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Sesuaikan Stok • ${item.name}',
                          style: BussnTypography.h3_20),
                      const SizedBox(height: BussnSpacing.xs),
                      Text(
                        'Stok saat ini: ${item.quantity} ${item.unit}',
                        style: BussnTypography.caption12,
                      ),
                      const SizedBox(height: BussnSpacing.md),
                      Wrap(
                        spacing: BussnSpacing.sm,
                        children: [
                          BussnChip(
                            label: 'Tambah (+)',
                            selected: isAdd,
                            onTap: () => setSheetState(() => isAdd = true),
                          ),
                          BussnChip(
                            label: 'Kurangi (-)',
                            selected: !isAdd,
                            onTap: () => setSheetState(() => isAdd = false),
                          ),
                        ],
                      ),
                      const SizedBox(height: BussnSpacing.md),
                      TextFormField(
                        controller: deltaCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Jumlah perubahan (${item.unit})',
                          errorText: errMsg,
                        ),
                      ),
                      const SizedBox(height: BussnSpacing.md),
                      Text('Alasan', style: BussnTypography.body14Medium),
                      const SizedBox(height: BussnSpacing.xs),
                      Wrap(
                        spacing: BussnSpacing.sm,
                        runSpacing: BussnSpacing.xs,
                        children: [
                          for (final (code, label) in reasons)
                            BussnChip(
                              label: label,
                              selected: reason == code,
                              onTap: () =>
                                  setSheetState(() => reason = code),
                            ),
                        ],
                      ),
                      const SizedBox(height: BussnSpacing.md),
                      TextFormField(
                        controller: minCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Batas minimum stok (${item.unit})',
                        ),
                      ),
                      const SizedBox(height: BussnSpacing.lg),
                      BussnButton(
                        label: 'Simpan Perubahan Stok',
                        isLoading: saving,
                        leadingIcon: Icons.check_rounded,
                        onPressed: saving
                            ? null
                            : () async {
                                final rawDelta = double.tryParse(
                                  deltaCtrl.text.replaceAll(',', '.').trim(),
                                );
                                final rawMin = double.tryParse(
                                  minCtrl.text.replaceAll(',', '.').trim(),
                                );
                                if (rawDelta == null || rawDelta < 0) {
                                  setSheetState(
                                    () => errMsg = 'Masukkan jumlah >= 0.',
                                  );
                                  return;
                                }
                                setSheetState(() {
                                  errMsg = null;
                                  saving = true;
                                });
                                try {
                                  final notifier =
                                      ref.read(bussnAppProvider.notifier);
                                  if (rawDelta > 0) {
                                    await notifier.adjustStock(
                                      itemMasterId: item.id,
                                      delta: isAdd ? rawDelta : -rawDelta,
                                      reason: reason,
                                    );
                                  }
                                  if (rawMin != null &&
                                      rawMin >= 0 &&
                                      rawMin != item.minThreshold) {
                                    await notifier.updateStockMinThreshold(
                                      itemMasterId: item.id,
                                      minStock: rawMin,
                                    );
                                  }
                                  if (sheetCtx.mounted) {
                                    Navigator.of(sheetCtx).pop();
                                  }
                                  if (!mounted) return;
                                  ScaffoldMessenger.of(context)
                                    ..hideCurrentSnackBar()
                                    ..showSnackBar(
                                      SnackBar(
                                        behavior: SnackBarBehavior.floating,
                                        backgroundColor: BussnColors.darkAction,
                                        content: Text(
                                          'Stok ${item.name} diperbarui.',
                                          style: BussnTypography.body14
                                              .copyWith(
                                            color: BussnColors.textOnDark,
                                          ),
                                        ),
                                      ),
                                    );
                                } catch (e) {
                                  setSheetState(() {
                                    saving = false;
                                    errMsg = 'Gagal menyimpan: $e';
                                  });
                                }
                              },
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    Future<void>.delayed(const Duration(milliseconds: 400), () {
      deltaCtrl.dispose();
      minCtrl.dispose();
    });
  }
}

class _StockLedgerRow extends StatelessWidget {
  const _StockLedgerRow({
    required this.item,
    required this.onAdjust,
  });

  final StockItemData item;
  final VoidCallback onAdjust;

  @override
  Widget build(BuildContext context) {
    final sample = item.toStockSample();

    final (String badgeLabel, Color badgeBg, Color badgeFg, Color barColor) =
        switch (item.status) {
      StockLevelStatus.tipis => (
        'Stok tipis',
        BussnColors.scoreOrangeBg,
        BussnColors.scoreOrangeText,
        BussnColors.scoreOrange,
      ),
      StockLevelStatus.minus => (
        'Periksa catatan',
        BussnColors.scoreRedBg,
        BussnColors.scoreRedText,
        BussnColors.scoreRed,
      ),
      StockLevelStatus.aman => (
        'Stok aman',
        BussnColors.scoreGreenBg,
        BussnColors.scoreGreenText,
        BussnColors.scoreGreen,
      ),
    };

    final double levelRatio = item.minThreshold <= 0
        ? (item.quantity > 0 ? 1.0 : 0.05)
        : (item.quantity / (item.minThreshold * 2.2)).clamp(0.06, 1.0);

    return BussnPressable(
      onTap: onAdjust,
      pressDepth: 1.0,
      semanticLabel: '${sample.name}, ${sample.qtyText}, $badgeLabel',
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: BussnSpacing.lg,
          vertical: BussnSpacing.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: double.infinity,
              child: Wrap(
                spacing: BussnSpacing.sm,
                runSpacing: BussnSpacing.xs,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    sample.name,
                    style: BussnTypography.body14Medium.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: BussnSpacing.sm + 2,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BussnRadius.pillAll,
                    ),
                    child: Text(
                      badgeLabel,
                      style: BussnTypography.caption12.copyWith(
                        color: badgeFg,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: BussnSpacing.sm),
            // Bar level stok tipis
            ClipRRect(
              borderRadius: BussnRadius.pillAll,
              child: Container(
                height: 7,
                width: double.infinity,
                color: BussnColors.surfaceNav,
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: levelRatio,
                  child: Container(
                    decoration: BoxDecoration(
                      color: barColor,
                      borderRadius: BussnRadius.pillAll,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: BussnSpacing.sm),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                spacing: BussnSpacing.sm,
                runSpacing: 2,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Text(
                    '${sample.qtyText} • ${sample.minText}',
                    style: BussnTypography.tabular(BussnTypography.caption12),
                  ),
                  Text(
                    sample.lastPriceText,
                    style: BussnTypography.tabular(
                      BussnTypography.caption12.copyWith(
                        color: BussnColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

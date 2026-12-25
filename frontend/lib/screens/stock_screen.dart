import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../data/dummy.dart';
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

  Future<void> _openAdjustSheet(StockItemData item) async {
    final sample = item.toStockSample();
    await showBussnSheet<void>(
      context: context,
      builder: (sheetCtx) {
        return Container(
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: BussnColors.borderStrong,
                      borderRadius: BussnRadius.pillAll,
                    ),
                  ),
                ),
                const SizedBox(height: BussnSpacing.lg),
                Text('Sesuaikan Stok Bahan', style: BussnTypography.h3_20),
                const SizedBox(height: 4),
                Text(
                  '${sample.name} • Saat ini ${sample.qtyText}',
                  style: BussnTypography.body14.copyWith(
                    color: BussnColors.textMuted,
                  ),
                ),
                const SizedBox(height: BussnSpacing.sm),
                Text(
                  'Stok boleh minus tanpa memblokir penjualan. Pilih penyesuaian cepat atau foto struk belanja.',
                  style: BussnTypography.caption12,
                ),
                const SizedBox(height: BussnSpacing.md),
                Wrap(
                  spacing: BussnSpacing.sm,
                  runSpacing: BussnSpacing.xs,
                  children: [
                    for (final delta in const [1.0, 5.0, -1.0])
                      BussnChip(
                        label: delta > 0
                            ? '+${delta.toInt()} ${item.unit}'
                            : '${delta.toInt()} ${item.unit}',
                        selected: false,
                        onTap: () async {
                          Navigator.of(sheetCtx).pop();
                          await ref
                              .read(bussnAppProvider.notifier)
                              .adjustStock(item.id, delta);
                          if (!mounted) return;
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(
                                behavior: SnackBarBehavior.floating,
                                backgroundColor: BussnColors.darkAction,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BussnRadius.inputAll,
                                ),
                                content: Text(
                                  'Stok ${item.name} disesuaikan (${delta > 0 ? "+${delta.toInt()}" : "${delta.toInt()}"} ${item.unit}).',
                                  style: BussnTypography.body14.copyWith(
                                    color: BussnColors.textOnDark,
                                  ),
                                ),
                              ),
                            );
                        },
                      ),
                  ],
                ),
                const SizedBox(height: BussnSpacing.lg),
                BussnButton(
                  label: 'Foto struk belanja bahan',
                  leadingIcon: Icons.document_scanner_rounded,
                  onPressed: () {
                    Navigator.of(sheetCtx).pop();
                    context.push('/catat/scan');
                  },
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
                  BussnChip(
                    label: _previewEmpty ? 'Tampilkan isi' : 'Cek kosong',
                    icon: Icons.inbox_outlined,
                    selected: _previewEmpty,
                    onTap: () => setState(() => _previewEmpty = !_previewEmpty),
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
                                onTapItem: () => _openAdjustSheet(item),
                              ),
                          ],
                        ),
                        const SizedBox(height: BussnSpacing.sm + 2),
                        Text(
                          'Stok minus tidak memblokir penjualan. Ketuk bahan untuk penyesuaian cepat.',
                          style: BussnTypography.caption12,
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

class _StockLedgerRow extends StatelessWidget {
  const _StockLedgerRow({
    required this.item,
    required this.onTapItem,
  });

  final StockItemData item;
  final VoidCallback onTapItem;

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
      onTap: onTapItem,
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

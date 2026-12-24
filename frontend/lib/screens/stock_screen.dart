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
import '../widgets/empty_state.dart';

/// Layar Daftar Stok Bahan Baku terhubung ke CatalogStockRepository via Riverpod.
/// Stok otomatis bertambah saat kamu menyimpan struk belanja bahan!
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

    return Scaffold(
      appBar: AppBar(title: const Text('Stok Bahan Baku')),
      body: BussnWarmCanvas(
        child: Column(
          children: [
            // Ringkasan stok tipis + filter
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(
                BussnSpacing.page,
                BussnSpacing.md,
                BussnSpacing.page,
                BussnSpacing.md,
              ),
              decoration: const BoxDecoration(
                color: BussnColors.surfaceNav,
                border: Border(bottom: BorderSide(color: BussnColors.border)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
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
                        onTap: () =>
                            setState(() => _previewEmpty = !_previewEmpty),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            Expanded(
              child: items.isEmpty
                  ? SingleChildScrollView(
                      padding: const EdgeInsets.all(BussnSpacing.page),
                      child: EmptyState(
                        title: 'Belum ada stok bahan tercatat',
                        message:
                            'Stok bahan baku bertambah otomatis setiap kali kamu memfoto struk belanja bahan.',
                        actionLabel: 'Foto struk belanja pertama',
                        onAction: () => context.push('/catat/scan'),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                        BussnSpacing.page,
                        BussnSpacing.lg,
                        BussnSpacing.page,
                        BussnSpacing.xl,
                      ),
                      itemCount: items.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: BussnSpacing.md),
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return BussnStaggeredEnter(
                          index: index,
                          child: _StockItemCard(
                            item: item.toStockSample(),
                            onRestockScan: () => context.push('/catat/scan'),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StockItemCard extends StatelessWidget {
  const _StockItemCard({
    required this.item,
    required this.onRestockScan,
  });

  final StockItemSample item;
  final VoidCallback onRestockScan;

  @override
  Widget build(BuildContext context) {
    final isWarning =
        item.status == StockLevelStatus.tipis ||
        item.status == StockLevelStatus.minus;

    final (String badgeLabel, Color badgeBg, Color badgeFg, IconData badgeIcon) =
        switch (item.status) {
      StockLevelStatus.tipis => (
        'Stok tipis',
        BussnColors.scoreOrangeBg,
        BussnColors.scoreOrangeText,
        Icons.warning_amber_rounded,
      ),
      StockLevelStatus.minus => (
        'Periksa catatan',
        BussnColors.scoreRedBg,
        BussnColors.scoreRedText,
        Icons.error_outline_rounded,
      ),
      StockLevelStatus.aman => (
        'Stok aman',
        BussnColors.scoreGreenBg,
        BussnColors.scoreGreenText,
        Icons.check_circle_outline_rounded,
      ),
    };

    final innerContent = Column(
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
                item.name,
                style: BussnTypography.title16.copyWith(
                  color: BussnColors.textPrimary,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: BussnSpacing.sm + 2,
                  vertical: BussnSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BussnRadius.pillAll,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(badgeIcon, size: 14, color: badgeFg),
                    const SizedBox(width: BussnSpacing.xs),
                    Flexible(
                      child: Text(
                        badgeLabel,
                        style: BussnTypography.caption12.copyWith(
                          color: badgeFg,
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
        const SizedBox(height: BussnSpacing.sm),
        SizedBox(
          width: double.infinity,
          child: Wrap(
            spacing: BussnSpacing.md,
            runSpacing: BussnSpacing.xs,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.qtyText,
                    style: BussnTypography.tabular(
                      BussnTypography.h3_20.copyWith(
                        color: BussnColors.textPrimary,
                      ),
                    ),
                  ),
                  Text(
                    item.minText,
                    style: BussnTypography.caption12.copyWith(
                      color: isWarning
                          ? BussnColors.textPrimary
                          : BussnColors.textMuted,
                      fontWeight: isWarning ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
              Text(
                item.lastPriceText,
                style: BussnTypography.tabular(
                  BussnTypography.caption12.copyWith(
                    color: BussnColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (isWarning) ...[
          const SizedBox(height: BussnSpacing.md),
          BussnButton(
            label: item.status == StockLevelStatus.minus
                ? 'Catat ulang belanja bahan'
                : 'Foto struk belanja bahan',
            variant: BussnButtonVariant.secondaryDark,
            leadingIcon: Icons.document_scanner_rounded,
            onPressed: onRestockScan,
          ),
        ],
      ],
    );

    if (isWarning) {
      return OrganicAmberCard(
        radius: BussnRadius.tile,
        child: innerContent,
      );
    }

    return Container(
      padding: const EdgeInsets.all(BussnSpacing.lg),
      decoration: BoxDecoration(
        color: BussnColors.surfaceCard,
        borderRadius: BussnRadius.tileAll,
        border: Border.all(color: BussnColors.border),
      ),
      child: innerContent,
    );
  }
}

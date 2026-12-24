import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../data/dummy.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';
import '../widgets/bussn_background.dart';
import '../widgets/bussn_button.dart';
import '../widgets/bussn_chip.dart';
import '../widgets/empty_state.dart';

/// Layar Katalog Produk & HPP (PRD C-01 & TASK_3.md langkah 6).
/// Produk dengan margin < 20% ditandai merah (ikon + teks), produk tanpa resep ditandai jelas,
/// dan tersedia keadaan kosong memakai EmptyState Task 1.
class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  String _filter = 'Semua';
  bool _previewEmpty = false;

  static const _filters = [
    'Semua',
    'Margin tipis',
    'Belum ada resep',
  ];

  List<ProductCatalogSample> get _visibleProducts {
    if (_previewEmpty) return const [];
    return BussnDummyData3B.catalogProducts.where((p) {
      switch (_filter) {
        case 'Margin tipis':
          return p.isLowMargin;
        case 'Belum ada resep':
          return !p.hasRecipe;
        default:
          return true;
      }
    }).toList();
  }

  void _openRecipeSheet(ProductCatalogSample product) {
    showBussnSheet<void>(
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
                Text(product.name, style: BussnTypography.h3_20),
                const SizedBox(height: BussnSpacing.xs),
                Text(
                  '${product.category} • Harga jual ${product.sellPriceText}',
                  style: BussnTypography.caption12.copyWith(fontSize: 13),
                ),
                const SizedBox(height: BussnSpacing.md),
                if (product.ingredients.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(BussnSpacing.lg),
                    decoration: BoxDecoration(
                      color: BussnColors.yellowFieldBg,
                      borderRadius: BussnRadius.inputAll,
                      border: Border.all(color: BussnColors.yellowFieldBorder),
                    ),
                    child: Text(
                      'Produk ini belum punya resep bahan baku. Tambahkan resep agar HPP dan margin usahamu terlihat jelas.',
                      style: BussnTypography.body14,
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(BussnSpacing.lg),
                    decoration: BoxDecoration(
                      color: BussnColors.surface,
                      borderRadius: BussnRadius.tileAll,
                      border: Border.all(color: BussnColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Takaran resep per porsi', style: BussnTypography.body14Medium),
                        const SizedBox(height: BussnSpacing.sm),
                        for (int i = 0; i < product.ingredients.length; i++) ...[
                          if (i > 0)
                            const Padding(
                              padding: EdgeInsets.symmetric(
                                vertical: BussnSpacing.xs + 2,
                              ),
                              child: Divider(),
                            ),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  product.ingredients[i].name,
                                  style: BussnTypography.body14,
                                ),
                              ),
                              const SizedBox(width: BussnSpacing.sm),
                              Text(
                                '${product.ingredients[i].qty} ${product.ingredients[i].unit}',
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
                const SizedBox(height: BussnSpacing.lg),
                BussnButton(
                  label: 'Ubah produk & resep',
                  leadingIcon: Icons.edit_outlined,
                  onPressed: () {
                    Navigator.of(sheetCtx).pop();
                    context.push('/katalog/form');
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
    final products = _visibleProducts;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Katalog & Resep'),
        actions: [
          BussnPressable(
            onTap: () => context.push('/stok'),
            semanticLabel: 'Buka daftar stok bahan',
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: BussnSpacing.md),
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.inventory_2_outlined,
                      size: 20,
                      color: BussnColors.textPrimary,
                    ),
                    const SizedBox(width: BussnSpacing.xs),
                    Text(
                      'Stok',
                      style: BussnTypography.body14Medium,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: BussnWarmCanvas(
        child: Column(
          children: [
            // Bar filter + pintasan stok & tambah produk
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
              child: products.isEmpty
                  ? SingleChildScrollView(
                      padding: const EdgeInsets.all(BussnSpacing.page),
                      child: EmptyState(
                        title: 'Belum ada produk di katalog',
                        message:
                            'Tambahkan produk pertama agar margin dan HPP usahamu terlihat jelas.',
                        actionLabel: 'Tambah produk pertama',
                        onAction: () => context.push('/katalog/form'),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                        BussnSpacing.page,
                        BussnSpacing.lg,
                        BussnSpacing.page,
                        BussnSpacing.xl,
                      ),
                      itemCount: products.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: BussnSpacing.md),
                      itemBuilder: (context, index) {
                        final p = products[index];
                        return BussnStaggeredEnter(
                          index: index,
                          child: _ProductCatalogCard(
                            product: p,
                            onTap: () => _openRecipeSheet(p),
                          ),
                        );
                      },
                    ),
            ),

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
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: BussnButton(
                      label: 'Cek Stok',
                      variant: BussnButtonVariant.secondaryCream,
                      leadingIcon: Icons.inventory_2_outlined,
                      onPressed: () => context.push('/stok'),
                    ),
                  ),
                  const SizedBox(width: BussnSpacing.md),
                  Expanded(
                    flex: 3,
                    child: BussnButton(
                      label: 'Tambah Produk',
                      leadingIcon: Icons.add_rounded,
                      onPressed: () => context.push('/katalog/form'),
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

class _ProductCatalogCard extends StatelessWidget {
  const _ProductCatalogCard({
    required this.product,
    required this.onTap,
  });

  final ProductCatalogSample product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final borderColor = product.isLowMargin
        ? BussnColors.scoreRed
        : !product.hasRecipe
            ? BussnColors.yellowFieldBorder
            : BussnColors.border;

    return BussnPressable(
      onTap: onTap,
      semanticLabel:
          '${product.name}, harga ${product.sellPriceText}, margin ${product.marginPercentText}',
      child: Container(
        padding: const EdgeInsets.all(BussnSpacing.lg),
        decoration: BoxDecoration(
          color: BussnColors.surfaceCard,
          borderRadius: BussnRadius.tileAll,
          border: Border.all(
            color: borderColor,
            width: product.isLowMargin || !product.hasRecipe ? 1.4 : 1.0,
          ),
          boxShadow: BussnShadows.tile,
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
                  Text(product.name, style: BussnTypography.title16),
                  Text(
                    product.sellPriceText,
                    style: BussnTypography.tabular(
                      BussnTypography.title16.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: BussnSpacing.xs),
            Wrap(
              spacing: BussnSpacing.sm,
              runSpacing: BussnSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(product.category, style: BussnTypography.caption12),
                if (product.isLowMargin)
                  _MarginBadge(
                    label: 'Margin tipis (${product.marginPercentText})',
                    bg: BussnColors.scoreRedBg,
                    fg: BussnColors.scoreRedText,
                    icon: Icons.warning_amber_rounded,
                  )
                else if (!product.hasRecipe)
                  const _MarginBadge(
                    label: 'Belum ada resep',
                    bg: BussnColors.yellowFieldBg,
                    fg: BussnColors.yellowFieldText,
                    icon: Icons.help_outline_rounded,
                  )
                else
                  _MarginBadge(
                    label: 'Margin ${product.marginPercentText}',
                    bg: BussnColors.scoreGreenBg,
                    fg: BussnColors.scoreGreenText,
                    icon: Icons.check_circle_outline_rounded,
                  ),
              ],
            ),
            const SizedBox(height: BussnSpacing.md),
            const Divider(),
            const SizedBox(height: BussnSpacing.sm),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                spacing: BussnSpacing.lg,
                runSpacing: BussnSpacing.xs,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Text(
                    'HPP: ${product.hppText}',
                    style: BussnTypography.tabular(BussnTypography.caption12),
                  ),
                  Text(
                    product.hasRecipe
                        ? 'Untung/porsi: ${product.marginRpText}'
                        : 'Ketuk untuk tambah resep',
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

class _MarginBadge extends StatelessWidget {
  const _MarginBadge({
    required this.label,
    required this.bg,
    required this.fg,
    required this.icon,
  });

  final String label;
  final Color bg;
  final Color fg;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: BussnSpacing.sm,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BussnRadius.pillAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: BussnSpacing.xs),
          Flexible(
            child: Text(
              label,
              style: BussnTypography.caption12.copyWith(
                color: fg,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

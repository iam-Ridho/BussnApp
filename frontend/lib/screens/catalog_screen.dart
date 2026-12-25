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

/// Layar Katalog Produk & HPP: tanpa aksi Stok ganda di AppBar (sisakan Cek Stok bawah),
/// kartu produk dengan tile monogram `#FFE093` (Hero ke Form Produk) + pil margin.
class CatalogScreen extends ConsumerStatefulWidget {
  const CatalogScreen({super.key});

  @override
  ConsumerState<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends ConsumerState<CatalogScreen> {
  String _filter = 'Semua';
  bool _previewEmpty = false;

  static const _filters = [
    'Semua',
    'Margin tipis',
    'Belum ada resep',
  ];

  List<ProductItemData> _filterProducts(List<ProductItemData> all) {
    if (_previewEmpty) return const [];
    return all.where((p) {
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

  Future<void> _confirmDeleteProduct(ProductItemData product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: BussnColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BussnRadius.cardAll),
        title: Text('Hapus produk ini?', style: BussnTypography.title16),
        content: Text(
          '"${product.name}" akan dihapus dari katalog usahamu.',
          style: BussnTypography.body14.copyWith(color: BussnColors.textMuted),
        ),
        actions: [
          BussnButton(
            label: 'Batalkan',
            variant: BussnButtonVariant.secondaryCream,
            onPressed: () => Navigator.of(dialogCtx).pop(false),
          ),
          const SizedBox(height: BussnSpacing.sm),
          BussnButton(
            label: 'Hapus produk',
            variant: BussnButtonVariant.secondaryDark,
            onPressed: () => Navigator.of(dialogCtx).pop(true),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await ref.read(bussnAppProvider.notifier).deleteProduct(product.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: BussnColors.darkAction,
          shape: RoundedRectangleBorder(borderRadius: BussnRadius.inputAll),
          content: Text(
            '"${product.name}" dihapus dari katalog.',
            style: BussnTypography.body14.copyWith(
              color: BussnColors.textOnDark,
            ),
          ),
        ),
      );
  }

  void _openRecipeSheet(ProductItemData item) {
    final product = item.toCatalogSample();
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
                const SizedBox(height: BussnSpacing.sm),
                // Ringkasan HPP, kemasan, & margin sesuai PRD C-01
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(BussnSpacing.md),
                  decoration: BoxDecoration(
                    color: BussnColors.surface,
                    borderRadius: BussnRadius.inputAll,
                    border: Border.all(color: BussnColors.hairline),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'HPP: ${product.hppText} • Kemasan: ${formatRupiah(item.packagingCost)}',
                        style: BussnTypography.tabular(
                          BussnTypography.caption12.copyWith(
                            color: BussnColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        product.hasRecipe
                            ? 'Margin: ${product.marginRpText} (${product.marginPercentText})${product.isLowMargin ? " • Di bawah 20%" : ""}'
                            : 'Margin belum tersedia sebelum resep bahan diisi.',
                        style: BussnTypography.caption12.copyWith(
                          color: product.isLowMargin
                              ? BussnColors.scoreRedText
                              : BussnColors.scoreGreenText,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'HPP & margin otomatis diperbarui saat harga bahan berubah dari struk baru.',
                        style: BussnTypography.caption12,
                      ),
                    ],
                  ),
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
                      border: Border.all(color: BussnColors.hairline),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Takaran resep per porsi',
                          style: BussnTypography.body14Medium,
                        ),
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
                    context.push('/katalog/form?id=${item.id}');
                  },
                ),
                const SizedBox(height: BussnSpacing.sm),
                BussnButton(
                  label: 'Hapus produk',
                  variant: BussnButtonVariant.secondaryDark,
                  leadingIcon: Icons.delete_outline_rounded,
                  onPressed: () {
                    Navigator.of(sheetCtx).pop();
                    _confirmDeleteProduct(item);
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
    final allProducts = ref.watch(bussnAppProvider.select((s) => s.products));
    final products = _filterProducts(allProducts);
    final lowMarginCount = allProducts.where((p) => p.isLowMargin).length;

    return Scaffold(
      // Hapus tombol Stok ganda di AppBar (sisakan Cek Stok di bilah bawah)
      appBar: AppBar(
        title: const Text('Katalog & Resep'),
      ),
      body: BussnWarmCanvas(
        rays: BussnRays.bottomRight,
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
              child: products.isEmpty
                  ? SingleChildScrollView(
                      padding: const EdgeInsets.all(BussnSpacing.page),
                      child: EmptyState(
                        art: BussnArt.boxes,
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
                      itemCount: products.length +
                          (lowMarginCount > 0 && _filter == 'Semua' ? 1 : 0),
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: BussnSpacing.md),
                      itemBuilder: (context, index) {
                        final hasBanner =
                            lowMarginCount > 0 && _filter == 'Semua';
                        if (hasBanner && index == 0) {
                          return BussnPressable(
                            onTap: () => setState(() => _filter = 'Margin tipis'),
                            semanticLabel: 'Lihat produk margin tipis di bawah 20 persen',
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: BussnSpacing.md,
                                vertical: BussnSpacing.sm + 2,
                              ),
                              decoration: BoxDecoration(
                                color: BussnColors.scoreRedBg,
                                borderRadius: BussnRadius.inputAll,
                                border: Border.all(
                                  color: BussnColors.scoreRed.withValues(alpha: 0.6),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.warning_amber_rounded,
                                    size: 18,
                                    color: BussnColors.scoreRedText,
                                  ),
                                  const SizedBox(width: BussnSpacing.sm),
                                  Expanded(
                                    child: Text(
                                      '$lowMarginCount produk bermargin < 20%. Ketuk untuk tinjau.',
                                      style: BussnTypography.caption12.copyWith(
                                        color: BussnColors.scoreRedText,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }
                        final p = products[hasBanner ? index - 1 : index];
                        return BussnStaggeredEnter(
                          index: index,
                          child: _ProductCatalogCard(
                            productId: p.id,
                            product: p.toCatalogSample(),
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
                border: Border(top: BorderSide(color: BussnColors.hairline)),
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

String productInitials(String name) {
  final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (words.isEmpty) return 'PR';
  if (words.length == 1) {
    return words.first.substring(0, words.first.length.clamp(1, 2)).toUpperCase();
  }
  return '${words[0][0]}${words[1][0]}'.toUpperCase();
}

class _ProductCatalogCard extends StatelessWidget {
  const _ProductCatalogCard({
    required this.productId,
    required this.product,
    required this.onTap,
  });

  final String productId;
  final ProductCatalogSample product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final borderColor = product.isLowMargin
        ? BussnColors.scoreRed.withValues(alpha: 0.7)
        : !product.hasRecipe
            ? BussnColors.yellowFieldBorder
            : BussnColors.hairline;

    return BussnPressable(
      onTap: onTap,
      semanticLabel:
          '${product.name}, harga ${product.sellPriceText}, margin ${product.marginPercentText}',
      child: Container(
        padding: const EdgeInsets.all(BussnSpacing.lg),
        decoration: BoxDecoration(
          color: BussnColors.surface,
          borderRadius: BussnRadius.cardAll,
          border: Border.all(
            color: borderColor,
            width: product.isLowMargin || !product.hasRecipe ? 1.5 : 1.0,
          ),
          boxShadow: BussnShadows.soft,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Hero(
                  tag: 'product-$productId',
                  child: Material(
                    type: MaterialType.transparency,
                    child: Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: BussnColors.primarySoft,
                        borderRadius: BussnRadius.tileAll,
                        boxShadow: BussnShadows.keycap(
                          BussnColors.pastelLip,
                          pressed: true,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          productInitials(product.name),
                          style: BussnTypography.title16.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: BussnSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              product.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: BussnTypography.title16,
                            ),
                          ),
                          const SizedBox(width: BussnSpacing.sm),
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
                      const SizedBox(height: 4),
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
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: BussnSpacing.md),
            Container(height: 1, color: BussnColors.hairline),
            const SizedBox(height: BussnSpacing.sm),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                spacing: BussnSpacing.md,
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

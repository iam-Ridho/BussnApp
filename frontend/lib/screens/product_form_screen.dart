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
import '../widgets/hairline_group.dart';
import '../widgets/money_field.dart';
import 'catalog_screen.dart' show productInitials;

/// Form produk & resep dengan header monogram (penerima Hero dari Katalog),
/// strip pratinjau margin live di atas, dan daftar resep dalam HairlineGroup.
class ProductFormScreen extends ConsumerStatefulWidget {
  const ProductFormScreen({super.key, this.productId});

  final String? productId;

  @override
  ConsumerState<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends ConsumerState<ProductFormScreen> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _packagingCtrl;

  String _selectedCategory = 'Minuman Kopi';
  late List<RecipeIngredientData> _ingredients;
  int _presetCursor = 0;
  String? _nameError;
  String? _priceError;
  bool _isEdit = false;

  static const _demoCategories = [
    'Minuman Kopi',
    'Minuman Teh',
    'Non-Kopi',
    'Camilan',
  ];

  static const _realCategories = [
    'Produk',
    'Makanan',
    'Minuman',
    'Jasa',
    'Lainnya',
  ];

  List<String> get _categories =>
      useDemoMode ? _demoCategories : _realCategories;

  @override
  void initState() {
    super.initState();
    final existing = widget.productId == null
        ? null
        : ref
            .read(bussnAppProvider)
            .products
            .where((p) => p.id == widget.productId)
            .firstOrNull;

    if (existing != null) {
      _isEdit = true;
      _nameCtrl = TextEditingController(text: existing.name);
      _priceCtrl = TextEditingController(
        text: formatRupiah(existing.sellPrice, withPrefix: false),
      );
      _packagingCtrl = TextEditingController(
        text: formatRupiah(existing.packagingCost, withPrefix: false),
      );
      _selectedCategory = _categories.contains(existing.category)
          ? existing.category
          : _categories.first;
      _ingredients = List<RecipeIngredientData>.from(existing.ingredients);
    } else {
      _isEdit = false;
      _selectedCategory = _categories.first;
      _nameCtrl = TextEditingController();
      _priceCtrl = TextEditingController();
      _packagingCtrl = TextEditingController(
        text: useDemoMode ? '1.200' : '0',
      );
      _ingredients = <RecipeIngredientData>[];
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    _packagingCtrl.dispose();
    super.dispose();
  }

  ProductItemData _buildPreviewModel() {
    return ProductItemData(
      id: widget.productId ?? 'prd_${DateTime.now().microsecondsSinceEpoch}',
      name: _nameCtrl.text.trim(),
      category: _selectedCategory,
      sellPrice: parseRupiah(_priceCtrl.text),
      packagingCost: parseRupiah(_packagingCtrl.text),
      ingredients: _ingredients,
    );
  }

  Future<void> _addIngredientRow() async {
    BussnMotion.lightHaptic();
    if (useDemoMode) {
      final presets = BussnDummyData3B.presetRecipeAdditions;
      final next = presets[_presetCursor % presets.length];
      setState(() {
        _ingredients.add(
          RecipeIngredientData(
            name: next.name,
            qty: next.qty,
            unit: next.unit,
            costEstimate: 1800,
          ),
        );
        _presetCursor++;
      });
      return;
    }

    final masterItems = ref.read(bussnAppProvider).masterItems;
    if (masterItems.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: BussnColors.darkAction,
            content: Text(
              'Belum ada bahan baku. Foto struk belanja bahan dulu agar bahan muncul di sini.',
              style: BussnTypography.body14.copyWith(
                color: BussnColors.textOnDark,
              ),
            ),
            action: SnackBarAction(
              label: 'Scan Struk',
              textColor: BussnColors.primary,
              onPressed: () => context.push('/catat/scan'),
            ),
          ),
        );
      return;
    }

    MasterItemData selected = masterItems.first;
    final qtyCtrl = TextEditingController(text: '1');
    String? qtyError;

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
                      Text('Pilih Bahan Baku', style: BussnTypography.h3_20),
                      const SizedBox(height: BussnSpacing.xs),
                      Text(
                        'Ambil bahan dari stok/struk untuk menghitung HPP otomatis.',
                        style: BussnTypography.caption12,
                      ),
                      const SizedBox(height: BussnSpacing.md),
                      Wrap(
                        spacing: BussnSpacing.sm,
                        runSpacing: BussnSpacing.xs,
                        children: [
                          for (final item in masterItems)
                            BussnChip(
                              label:
                                  '${item.name} (${formatRupiah(item.lastUnitPrice)}/${item.unit})',
                              selected: selected.id == item.id,
                              onTap: () =>
                                  setSheetState(() => selected = item),
                            ),
                        ],
                      ),
                      const SizedBox(height: BussnSpacing.md),
                      TextFormField(
                        controller: qtyCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Takaran per porsi (${selected.unit})',
                          hintText: 'Contoh: 1 atau 0.25',
                          errorText: qtyError,
                        ),
                      ),
                      const SizedBox(height: BussnSpacing.lg),
                      BussnButton(
                        label: 'Tambahkan ke Resep',
                        leadingIcon: Icons.add_rounded,
                        onPressed: () {
                          final parsed = double.tryParse(
                            qtyCtrl.text.replaceAll(',', '.').trim(),
                          );
                          if (parsed == null || parsed <= 0) {
                            setSheetState(
                              () => qtyError = 'Masukkan takaran > 0.',
                            );
                            return;
                          }
                          final qtyStr = parsed == parsed.roundToDouble()
                              ? parsed.toInt().toString()
                              : parsed.toString();
                          setState(() {
                            _ingredients.add(
                              RecipeIngredientData(
                                itemMasterId: selected.id,
                                name: selected.name,
                                qty: qtyStr,
                                unit: selected.unit,
                                costEstimate:
                                    (parsed * selected.lastUnitPrice).round(),
                                unitPrice: selected.lastUnitPrice,
                              ),
                            );
                          });
                          Navigator.of(sheetCtx).pop();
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

    Future<void>.delayed(const Duration(milliseconds: 400), qtyCtrl.dispose);
  }

  Future<void> _saveProduct() async {
    final cleanName = _nameCtrl.text.trim();
    final sellPrice = parseRupiah(_priceCtrl.text);

    bool hasErr = false;
    if (cleanName.isEmpty) {
      _nameError = 'Isi nama produk terlebih dulu.';
      hasErr = true;
    }
    if (sellPrice <= 0) {
      _priceError = 'Isi harga jual lebih dari Rp0.';
      hasErr = true;
    }
    if (hasErr) {
      setState(() {});
      return;
    }

    BussnMotion.lightHaptic();
    final payload = _buildPreviewModel();
    try {
      await ref.read(bussnAppProvider.notifier).saveProduct(payload);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: BussnColors.darkAction,
            content: Text(
              'Gagal menyimpan produk: $e',
              style: BussnTypography.body14.copyWith(
                color: BussnColors.textOnDark,
              ),
            ),
          ),
        );
      return;
    }
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: BussnColors.darkAction,
          shape: RoundedRectangleBorder(borderRadius: BussnRadius.inputAll),
          content: Text(
            _isEdit
                ? '"$cleanName" berhasil diperbarui.'
                : '"$cleanName" ditambahkan ke katalog.',
            style: BussnTypography.body14.copyWith(
              color: BussnColors.textOnDark,
            ),
          ),
        ),
      );
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/katalog');
    }
  }

  Future<void> _deleteCurrentProduct() async {
    if (!_isEdit || widget.productId == null) return;
    await ref.read(bussnAppProvider.notifier).deleteProduct(widget.productId!);
    if (!mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/katalog');
    }
  }

  @override
  Widget build(BuildContext context) {
    final preview = _buildPreviewModel();
    final monogramTile = Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: BussnColors.primarySoft,
        borderRadius: BussnRadius.tileAll,
        boxShadow: BussnShadows.keycap(BussnColors.pastelLip, pressed: true),
      ),
      child: Center(
        child: Text(
          productInitials(
            _nameCtrl.text.trim().isEmpty ? 'Produk Baru' : _nameCtrl.text,
          ),
          style: BussnTypography.h3_20.copyWith(fontWeight: FontWeight.w800),
        ),
      ),
    );

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: const Text('Form Produk & Resep'),
      ),
      body: BussnWarmCanvas(
        rays: BussnRays.topLeft,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(
                  BussnSpacing.page,
                  BussnSpacing.md,
                  BussnSpacing.page,
                  BussnSpacing.xl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header monogram (Hero jika ubah produk) + strip pratinjau margin live
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(BussnSpacing.lg),
                      decoration: BoxDecoration(
                        color: BussnColors.surface,
                        borderRadius: BussnRadius.cardAll,
                        boxShadow: BussnShadows.soft,
                      ),
                      child: Row(
                        children: [
                          if (widget.productId != null)
                            Hero(
                              tag: 'product-${widget.productId}',
                              child: Material(
                                type: MaterialType.transparency,
                                child: monogramTile,
                              ),
                            )
                          else
                            monogramTile,
                          const SizedBox(width: BussnSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _nameCtrl.text.trim().isEmpty
                                      ? 'Produk baru'
                                      : _nameCtrl.text.trim(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: BussnTypography.title16.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  preview.hasRecipe && preview.sellPrice > 0
                                      ? 'HPP ${preview.hppText} • Margin ${preview.marginPercentText}'
                                      : 'Isi harga jual & resep untuk estimasi margin',
                                  style: BussnTypography.tabular(
                                    BussnTypography.caption12.copyWith(
                                      color: preview.hasRecipe &&
                                              preview.sellPrice > 0
                                          ? BussnColors.scoreGreenText
                                          : BussnColors.textMuted,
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

                    const SizedBox(height: BussnSpacing.lg),

                    // Info dasar produk dikelompokkan dalam kartu lembut
                    Container(
                      padding: const EdgeInsets.all(BussnSpacing.lg),
                      decoration: BoxDecoration(
                        color: BussnColors.surfaceCard,
                        borderRadius: BussnRadius.cardAll,
                        boxShadow: BussnShadows.soft,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Nama produk', style: BussnTypography.body14Medium),
                          const SizedBox(height: BussnSpacing.sm),
                          TextFormField(
                            controller: _nameCtrl,
                            style: BussnTypography.body14Medium,
                            onChanged: (_) => setState(() => _nameError = null),
                            decoration: InputDecoration(
                              hintText: 'Contoh: Es Kopi Susu Gula Aren',
                              errorText: _nameError,
                            ),
                          ),
                          const SizedBox(height: BussnSpacing.md),
                          Text(
                            'Kategori menu',
                            style: BussnTypography.body14Medium,
                          ),
                          const SizedBox(height: BussnSpacing.xs),
                          Wrap(
                            spacing: BussnSpacing.sm,
                            runSpacing: BussnSpacing.xs,
                            children: [
                              for (final cat in _categories)
                                BussnChip(
                                  label: cat,
                                  selected: _selectedCategory == cat,
                                  onTap: () =>
                                      setState(() => _selectedCategory = cat),
                                ),
                            ],
                          ),
                          const SizedBox(height: BussnSpacing.md),
                          MoneyField(
                            label: 'Harga jual per porsi',
                            controller: _priceCtrl,
                            errorText: _priceError,
                            onChanged: (_) => setState(() => _priceError = null),
                          ),
                          const SizedBox(height: BussnSpacing.md),
                          MoneyField(
                            label: 'Biaya kemasan per porsi',
                            controller: _packagingCtrl,
                            helperText:
                                'Termasuk cup, tutup, sedotan, atau kantong.',
                            onChanged: (_) => setState(() {}),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: BussnSpacing.xl),

                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        spacing: BussnSpacing.sm,
                        runSpacing: BussnSpacing.xs,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            'Resep bahan baku (${_ingredients.length})',
                            style: BussnTypography.title16,
                          ),
                          BussnChip(
                            label: 'Tambah bahan',
                            icon: Icons.add_rounded,
                            selected: true,
                            onTap: _addIngredientRow,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Isi takaran bahan per 1 porsi agar HPP dan pengurangan stok otomatis.',
                      style: BussnTypography.caption12,
                    ),
                    const SizedBox(height: BussnSpacing.md),

                    if (_ingredients.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(BussnSpacing.lg),
                        decoration: BoxDecoration(
                          color: BussnColors.yellowFieldBg,
                          borderRadius: BussnRadius.inputAll,
                          border: Border.all(
                            color: BussnColors.yellowFieldBorder,
                          ),
                        ),
                        child: Text(
                          'Belum ada bahan resep. Kamu tetap bisa simpan produk, tapi statusnya akan ditandai "Belum ada resep".',
                          style: BussnTypography.body14,
                        ),
                      )
                    else
                      HairlineGroup(
                        children: [
                          for (int i = 0; i < _ingredients.length; i++)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: BussnSpacing.md,
                                vertical: BussnSpacing.sm,
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 34,
                                    height: 34,
                                    decoration: BoxDecoration(
                                      color: BussnColors.primarySoft,
                                      borderRadius: BussnRadius.chipAll,
                                    ),
                                    child: const Icon(
                                      Icons.kitchen_rounded,
                                      size: 18,
                                      color: BussnColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(width: BussnSpacing.md),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _ingredients[i].name,
                                          style: BussnTypography.body14Medium,
                                        ),
                                        Text(
                                          'Takaran: ${_ingredients[i].qty} ${_ingredients[i].unit}',
                                          style: BussnTypography.tabular(
                                            BussnTypography.caption12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  BussnPressable(
                                    onTap: () =>
                                        setState(() => _ingredients.removeAt(i)),
                                    semanticLabel:
                                        'Hapus bahan ${_ingredients[i].name}',
                                    child: const SizedBox(
                                      width: BussnSpacing.touchMin,
                                      height: BussnSpacing.touchMin,
                                      child: Icon(
                                        Icons.delete_outline_rounded,
                                        color: BussnColors.scoreRedText,
                                        size: 20,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),

                    const SizedBox(height: BussnSpacing.lg),

                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(BussnSpacing.lg),
                      decoration: BoxDecoration(
                        color: BussnColors.primarySoft,
                        borderRadius: BussnRadius.tileAll,
                        boxShadow: BussnShadows.keycap(
                          BussnColors.pastelLip,
                          pressed: true,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Estimasi HPP & Margin',
                            style: BussnTypography.body14Medium,
                          ),
                          const SizedBox(height: BussnSpacing.xs),
                          Text(
                            preview.hasRecipe && preview.sellPrice > 0
                                ? 'HPP: ${preview.hppText} • Margin: ${preview.marginRpText} (${preview.marginPercentText})'
                                : 'Isi harga jual & minimal 1 bahan untuk melihat estimasi.',
                            style: BussnTypography.tabular(
                              BussnTypography.title16,
                            ),
                          ),
                          const SizedBox(height: BussnSpacing.xs),
                          Text(
                            'Harga bahan diperbarui otomatis dari struk belanja yang kamu konfirmasi.',
                            style: BussnTypography.caption12.copyWith(
                              color: BussnColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  BussnButton(
                    label: 'Simpan Produk & Resep',
                    leadingIcon: Icons.check_rounded,
                    onPressed: _saveProduct,
                  ),
                  if (_isEdit) ...[
                    const SizedBox(height: BussnSpacing.sm),
                    BussnButton(
                      label: 'Hapus Produk',
                      variant: BussnButtonVariant.secondaryDark,
                      leadingIcon: Icons.delete_outline_rounded,
                      onPressed: _deleteCurrentProduct,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

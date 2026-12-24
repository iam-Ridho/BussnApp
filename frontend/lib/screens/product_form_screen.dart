import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../data/dummy.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';
import '../widgets/bussn_background.dart';
import '../widgets/bussn_button.dart';
import '../widgets/bussn_chip.dart';
import '../widgets/money_field.dart';

/// Form tambah/ubah produk dan resep bahan baku (TASK_3.md langkah 6 & PRD C-01).
/// Angka pratinjau HPP & Margin bersifat statis tiruan (tanpa perhitungan bisnis).
class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({super.key});

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final TextEditingController _nameCtrl =
      TextEditingController(text: 'Es Kopi Susu Gula Aren');
  final TextEditingController _priceCtrl =
      TextEditingController(text: '18.000');
  final TextEditingController _packagingCtrl =
      TextEditingController(text: '1.200');

  String _selectedCategory = 'Minuman Kopi';
  late List<RecipeIngredientSample> _ingredients;
  int _presetCursor = 0;
  String? _nameError;

  static const _categories = [
    'Minuman Kopi',
    'Minuman Teh',
    'Non-Kopi',
    'Camilan',
  ];

  @override
  void initState() {
    super.initState();
    _ingredients = List<RecipeIngredientSample>.from(
      BussnDummyData3B.catalogProducts.first.ingredients,
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    _packagingCtrl.dispose();
    super.dispose();
  }

  void _addIngredientRow() {
    BussnMotion.lightHaptic();
    final presets = BussnDummyData3B.presetRecipeAdditions;
    final next = presets[_presetCursor % presets.length];
    setState(() {
      _ingredients.add(next);
      _presetCursor++;
    });
  }

  void _saveProduct() {
    if (_nameCtrl.text.trim().isEmpty) {
      setState(() => _nameError = 'Isi nama produk terlebih dulu.');
      return;
    }
    BussnMotion.lightHaptic();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: BussnColors.darkAction,
          shape: RoundedRectangleBorder(borderRadius: BussnRadius.inputAll),
          content: Text(
            '"${_nameCtrl.text.trim()}" tersimpan ke katalog (tampilan saja).',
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(title: const Text('Form Produk & Resep')),
      body: BussnWarmCanvas(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(
                  BussnSpacing.page,
                  BussnSpacing.lg,
                  BussnSpacing.page,
                  BussnSpacing.xl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Info dasar produk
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
                          Text(
                            'Nama produk',
                            style: BussnTypography.body14Medium,
                          ),
                          const SizedBox(height: BussnSpacing.sm),
                          TextFormField(
                            controller: _nameCtrl,
                            style: BussnTypography.body14Medium,
                            onChanged: (_) {
                              if (_nameError != null) {
                                setState(() => _nameError = null);
                              }
                            },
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
                          ),
                          const SizedBox(height: BussnSpacing.md),
                          MoneyField(
                            label: 'Biaya kemasan per porsi',
                            controller: _packagingCtrl,
                            helperText: 'Termasuk cup, tutup, sedotan, atau kantong.',
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: BussnSpacing.xl),

                    // Resep bahan baku per porsi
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
                    const SizedBox(height: BussnSpacing.xs),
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
                      for (int i = 0; i < _ingredients.length; i++) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: BussnSpacing.md,
                            vertical: BussnSpacing.sm,
                          ),
                          decoration: BoxDecoration(
                            color: BussnColors.surface,
                            borderRadius: BussnRadius.inputAll,
                            border: Border.all(color: BussnColors.border),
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
                                  crossAxisAlignment: CrossAxisAlignment.start,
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
                                semanticLabel: 'Hapus bahan ${_ingredients[i].name}',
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
                        const SizedBox(height: BussnSpacing.sm),
                      ],

                    const SizedBox(height: BussnSpacing.lg),

                    // Kartu ringkasan contoh HPP & Margin (angka statis tiruan)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(BussnSpacing.lg),
                      decoration: BoxDecoration(
                        color: BussnColors.primarySoft,
                        borderRadius: BussnRadius.tileAll,
                        border: Border.all(color: BussnColors.primaryPressed),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Contoh estimasi HPP & Margin',
                            style: BussnTypography.body14Medium,
                          ),
                          const SizedBox(height: BussnSpacing.xs),
                          Text(
                            'HPP: Rp9.200 • Margin: Rp8.800 (49%)',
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
                border: Border(top: BorderSide(color: BussnColors.border)),
              ),
              child: BussnButton(
                label: 'Simpan Produk & Resep',
                leadingIcon: Icons.check_rounded,
                onPressed: _saveProduct,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

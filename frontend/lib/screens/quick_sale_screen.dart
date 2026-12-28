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
import '../widgets/receipt_card.dart';

/// Layar Penjualan Cepat: jendela nominal krem besar (48 sp w800),
/// preset 2×2 tile ringkas (Row+Expanded, tanpa Scrollable baru), keypad keycap krem,
/// CTA keycap emas. Tetap memakai SingleChildScrollView.
class QuickSaleScreen extends ConsumerStatefulWidget {
  const QuickSaleScreen({super.key});

  @override
  ConsumerState<QuickSaleScreen> createState() => _QuickSaleScreenState();
}

class _QuickSaleScreenState extends ConsumerState<QuickSaleScreen> {
  String _digits = useDemoMode ? '25000' : '0';
  String _selectedPayment = BussnDummy.paymentMethods[1]; // QRIS
  String? _selectedPresetLabel;
  String? _selectedProductId;
  int _selectedProductUnitPrice = 0;
  int _productQty = 1;
  bool _saved = false;
  int _saveReplayKey = 0;

  String get _formattedNominal {
    if (_digits.isEmpty) return 'Rp0';
    final buf = StringBuffer();
    for (int i = 0; i < _digits.length; i++) {
      final posFromRight = _digits.length - i;
      buf.write(_digits[i]);
      if (posFromRight > 1 && posFromRight % 3 == 1) {
        buf.write('.');
      }
    }
    return 'Rp$buf';
  }

  void _appendKey(String key) {
    if (_digits.length >= 10) return;
    setState(() {
      _selectedPresetLabel = null;
      _selectedProductId = null;
      _selectedProductUnitPrice = 0;
      _productQty = 1;
      if (_digits == '0') {
        _digits = key == '000' ? '0' : key;
      } else {
        final next = '$_digits$key';
        _digits = next.length > 10 ? next.substring(0, 10) : next;
      }
    });
  }

  void _backspace() {
    if (_digits.isEmpty) return;
    setState(() {
      _selectedPresetLabel = null;
      _selectedProductId = null;
      _selectedProductUnitPrice = 0;
      _productQty = 1;
      _digits = _digits.substring(0, _digits.length - 1);
    });
  }

  void _clearAll() {
    setState(() {
      _selectedPresetLabel = null;
      _selectedProductId = null;
      _selectedProductUnitPrice = 0;
      _productQty = 1;
      _digits = '';
    });
  }

  void _pickPreset(QuickSalePreset preset, {String? productId, int? unitPrice}) {
    setState(() {
      _digits = preset.digits;
      _selectedPresetLabel = preset.label;
      _selectedProductId = productId;
      _selectedProductUnitPrice = unitPrice ?? parseRupiah(preset.digits);
      _productQty = 1;
    });
  }

  void _changeProductQty(int delta) {
    final nextQty = (_productQty + delta).clamp(1, 99);
    setState(() {
      _productQty = nextQty;
      if (_selectedProductUnitPrice > 0) {
        _digits = '${_selectedProductUnitPrice * nextQty}';
      }
    });
  }

  Future<void> _saveSale() async {
    final amount = parseRupiah(_digits);
    if (amount <= 0) return;
    BussnMotion.lightHaptic();

    await ref.read(bussnAppProvider.notifier).quickSale(
          amount: amount,
          productId: _selectedProductId,
          qty: _productQty.toDouble(),
          paymentMethod: _selectedPayment,
          label: _selectedPresetLabel,
        );
    if (!mounted) return;

    setState(() {
      _saved = true;
      _saveReplayKey++;
    });
  }

  ReceiptSample get _savedReceipt {
    final base = BussnDummy.quickSaleSavedSample;
    return ReceiptSample(
      storeName: base.storeName,
      dateTimeText: base.dateTimeText,
      receiptCode: base.receiptCode,
      categoryTag: base.categoryTag,
      items: [
        ReceiptLine(
          _selectedPresetLabel ?? 'Penjualan Cepat',
          '1x',
          _formattedNominal,
        ),
      ],
      totalText: _formattedNominal,
      paymentMethod: '$_selectedPayment Usaha',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_saved ? 'Penjualan Tersimpan' : 'Penjualan Cepat'),
      ),
      body: BussnWarmCanvas(
        rays: BussnRays.topLeft,
        child: _saved ? _buildSavedView() : _buildKeypadView(),
      ),
    );
  }

  Widget _buildKeypadView() {
    final canSave = _digits.isNotEmpty && _digits != '0';
    final products = ref.watch(bussnAppProvider.select((s) => s.products));
    final presets = useDemoMode
        ? BussnDummy.quickSalePresets
        : products
            .take(4)
            .map(
              (p) => QuickSalePreset(
                label: p.name,
                digits: '${p.sellPrice}',
                displayText: formatRupiah(p.sellPrice),
              ),
            )
            .toList();

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        BussnSpacing.page,
        BussnSpacing.md,
        BussnSpacing.page,
        MediaQuery.paddingOf(context).bottom + BussnSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Jendela nominal krem besar 48 sp w800
          Container(
            padding: const EdgeInsets.all(BussnSpacing.page),
            decoration: BoxDecoration(
              color: BussnColors.surfaceCard,
              borderRadius: BussnRadius.cardAll,
              boxShadow: BussnShadows.soft,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _selectedPresetLabel ?? 'Nominal penjualan',
                        style: BussnTypography.caption12.copyWith(
                          color: BussnColors.textMuted,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (canSave)
                      BussnPressable(
                        onTap: _clearAll,
                        semanticLabel: 'Hapus semua angka',
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: BussnSpacing.sm,
                            vertical: BussnSpacing.xs,
                          ),
                          child: Text(
                            'Reset',
                            style: BussnTypography.caption12.copyWith(
                              color: BussnColors.textAccentLink,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: BussnSpacing.xs),
                SizedBox(
                  height: 58,
                  width: double.infinity,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      _formattedNominal,
                      style: BussnTypography.display48.copyWith(
                        color: canSave
                            ? BussnColors.textPrimary
                            : BussnColors.textMuted,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: BussnSpacing.md),
                if (_selectedProductId != null) ...[
                  Row(
                    children: [
                      Text(
                        'Jumlah (${_selectedPresetLabel ?? 'Produk'})',
                        style: BussnTypography.caption12.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      BussnChip(
                        label: '-',
                        onTap: () => _changeProductQty(-1),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: BussnSpacing.sm,
                        ),
                        child: Text(
                          '${_productQty}x',
                          style: BussnTypography.tabular(
                            BussnTypography.title16,
                          ),
                        ),
                      ),
                      BussnChip(
                        label: '+',
                        onTap: () => _changeProductQty(1),
                      ),
                    ],
                  ),
                  const SizedBox(height: BussnSpacing.sm),
                ],
                Wrap(
                  spacing: BussnSpacing.sm,
                  runSpacing: BussnSpacing.xs,
                  children: [
                    for (final method in BussnDummy.paymentMethods)
                      BussnChip(
                        label: method,
                        selected: _selectedPayment == method,
                        onTap: () => setState(() => _selectedPayment = method),
                      ),
                  ],
                ),
              ],
            ),
          ),

          if (presets.isNotEmpty) ...[
            const SizedBox(height: BussnSpacing.md),

            // 4 preset ringkas 2×2 tile (nama atas, harga bawah — tidak menumpuk 4 baris)
            Text(
              'Pilih cepat menu populer',
              style: BussnTypography.caption12.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: BussnSpacing.xs + 2),
            for (int row = 0; row < (presets.length / 2).ceil(); row++) ...[
              if (row > 0) const SizedBox(height: BussnSpacing.sm),
              Row(
                children: [
                  for (int col = 0; col < 2; col++) ...[
                    if (col > 0) const SizedBox(width: BussnSpacing.sm),
                    if (row * 2 + col < presets.length)
                      Expanded(
                        child: _PresetCompactTile(
                          preset: presets[row * 2 + col],
                          selected: _selectedPresetLabel ==
                              presets[row * 2 + col].label,
                          onTap: () {
                            final idx = row * 2 + col;
                            final prod = !useDemoMode && idx < products.length
                                ? products[idx]
                                : null;
                            _pickPreset(
                              presets[idx],
                              productId: prod?.id,
                              unitPrice: prod?.sellPrice,
                            );
                          },
                        ),
                      )
                    else
                      const Spacer(),
                  ],
                ],
              ),
            ],
          ],

          const SizedBox(height: BussnSpacing.lg),

          // Keypad keycap krem 4×3
          _BigNumericKeypad(
            onKey: _appendKey,
            onBackspace: _backspace,
          ),

          const SizedBox(height: BussnSpacing.lg),

          BussnButton(
            label: canSave
                ? 'Catat $_formattedNominal'
                : 'Masukkan nominal dulu',
            leadingIcon: Icons.point_of_sale_rounded,
            onPressed: canSave ? _saveSale : null,
          ),
        ],
      ),
    );
  }

  Widget _buildSavedView() {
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
            receipt: _savedReceipt,
            replayKey: _saveReplayKey,
          ),
          const SizedBox(height: BussnSpacing.xl),
          BussnButton(
            label: 'Catat penjualan lagi',
            leadingIcon: Icons.add_rounded,
            onPressed: () => setState(() {
              _saved = false;
              _digits = '';
              _selectedPresetLabel = null;
            }),
          ),
          const SizedBox(height: BussnSpacing.md),
          BussnButton(
            label: 'Kembali ke Beranda',
            variant: BussnButtonVariant.secondaryCream,
            onPressed: () => context.go('/beranda'),
          ),
        ],
      ),
    );
  }
}

class _PresetCompactTile extends StatelessWidget {
  const _PresetCompactTile({
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  final QuickSalePreset preset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return BussnPressable(
      onTap: onTap,
      semanticLabel: '${preset.label} ${preset.displayText}',
      child: Padding(
        padding: const EdgeInsets.only(bottom: 3),
        child: AnimatedContainer(
          duration: BussnMotion.duration(context, BussnMotion.pressDuration),
          constraints: const BoxConstraints(minHeight: BussnSpacing.touchMin),
          padding: const EdgeInsets.symmetric(
            horizontal: BussnSpacing.md,
            vertical: BussnSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: selected ? BussnColors.primarySoft : BussnColors.surface,
            borderRadius: BussnRadius.tileAll,
            border: Border.all(
              color: selected ? BussnColors.primaryPressed : BussnColors.hairline,
              width: selected ? 1.5 : 1.0,
            ),
            boxShadow: BussnShadows.keycap(
              selected ? BussnColors.pastelLip : BussnColors.creamLip,
              pressed: !selected,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                preset.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: BussnTypography.caption12.copyWith(
                  color: BussnColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                preset.displayText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: BussnTypography.tabular(
                  BussnTypography.caption12.copyWith(
                    color: BussnColors.textAccentLink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BigNumericKeypad extends StatelessWidget {
  const _BigNumericKeypad({
    required this.onKey,
    required this.onBackspace,
  });

  final ValueChanged<String> onKey;
  final VoidCallback onBackspace;

  static const _rows = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9'],
    ['000', '0', 'BACK'],
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (int r = 0; r < _rows.length; r++) ...[
          if (r > 0) const SizedBox(height: BussnSpacing.sm),
          Row(
            children: [
              for (int c = 0; c < _rows[r].length; c++) ...[
                if (c > 0) const SizedBox(width: BussnSpacing.sm + 2),
                Expanded(
                  child: _rows[r][c] == 'BACK'
                      ? _KeypadTile(
                          isBackspace: true,
                          label: 'Hapus',
                          onTap: onBackspace,
                        )
                      : _KeypadTile(
                          label: _rows[r][c],
                          onTap: () => onKey(_rows[r][c]),
                        ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

class _KeypadTile extends StatelessWidget {
  const _KeypadTile({
    required this.label,
    required this.onTap,
    this.isBackspace = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool isBackspace;

  @override
  Widget build(BuildContext context) {
    return BussnPressable(
      onTap: onTap,
      pressDepth: 3.0,
      semanticLabel: isBackspace ? 'Hapus satu digit' : 'Angka $label',
      child: Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Container(
          height: 56,
          decoration: BoxDecoration(
            color: isBackspace ? BussnColors.surfaceInput : BussnColors.surface,
            borderRadius: BussnRadius.tileAll,
            border: Border.all(color: BussnColors.hairline),
            boxShadow: BussnShadows.keycap(BussnColors.creamLip),
          ),
          child: Center(
            child: isBackspace
                ? const Icon(
                    Icons.backspace_outlined,
                    size: 24,
                    color: BussnColors.textPrimary,
                  )
                : Text(
                    label,
                    style: BussnTypography.tabular(
                      BussnTypography.h3_20.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

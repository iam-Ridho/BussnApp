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
import '../widgets/receipt_card.dart';

/// Layar Penjualan Cepat dengan keypad besar responsif (skala 0,97 + haptik tiap sentuhan).
/// Menyimpan penjualan ke TransactionRepository via Riverpod (muncul di Transaksi, Beranda, & Laporan).
class QuickSaleScreen extends ConsumerStatefulWidget {
  const QuickSaleScreen({super.key});

  @override
  ConsumerState<QuickSaleScreen> createState() => _QuickSaleScreenState();
}

class _QuickSaleScreenState extends ConsumerState<QuickSaleScreen> {
  String _digits = '25000';
  String _selectedPayment = BussnDummy.paymentMethods[1]; // QRIS
  String? _selectedPresetLabel;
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
      _digits = _digits.substring(0, _digits.length - 1);
    });
  }

  void _clearAll() {
    setState(() {
      _selectedPresetLabel = null;
      _digits = '';
    });
  }

  void _pickPreset(QuickSalePreset preset) {
    setState(() {
      _digits = preset.digits;
      _selectedPresetLabel = preset.label;
    });
  }

  Future<void> _saveSale() async {
    final amount = parseRupiah(_digits);
    if (amount <= 0) return;
    BussnMotion.lightHaptic();

    final tx = AppTransaction(
      id: 'tx_sale_${DateTime.now().microsecondsSinceEpoch}',
      title: _selectedPresetLabel ?? 'Penjualan Cepat',
      subtitle: 'Penjualan Cepat • $_selectedPayment',
      dateText: 'Hari ini • Baru saja',
      amount: amount,
      isIncome: true,
      categoryCode: 'penjualan',
      tag: 'usaha',
      sourceLabel: 'Penjualan Cepat',
      isToday: true,
    );
    await ref.read(bussnAppProvider.notifier).addTransaction(tx);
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
        child: _saved ? _buildSavedView() : _buildKeypadView(),
      ),
    );
  }

  Widget _buildKeypadView() {
    final canSave = _digits.isNotEmpty && _digits != '0';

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
          // Layar nominal besar tabular
          Container(
            padding: const EdgeInsets.all(BussnSpacing.page),
            decoration: BoxDecoration(
              color: BussnColors.surfaceCard,
              borderRadius: BussnRadius.cardAll,
              border: Border.all(color: BussnColors.border),
              boxShadow: BussnShadows.card,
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
                  height: 54,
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

          const SizedBox(height: BussnSpacing.md),

          // Pilihan cepat produk tiruan
          Text('Pilih cepat menu populer', style: BussnTypography.caption12),
          const SizedBox(height: BussnSpacing.xs),
          Wrap(
            spacing: BussnSpacing.sm,
            runSpacing: BussnSpacing.xs,
            children: [
              for (final preset in BussnDummy.quickSalePresets)
                BussnChip(
                  label: '${preset.label} • ${preset.displayText}',
                  selected: _selectedPresetLabel == preset.label,
                  onTap: () => _pickPreset(preset),
                ),
            ],
          ),

          const SizedBox(height: BussnSpacing.lg),

          // Keypad besar 4x3 (setiap tombol >= 56 dp, skala 0,97 + haptik tiap tap)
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
          if (r > 0) const SizedBox(height: BussnSpacing.sm + 2),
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
      semanticLabel: isBackspace ? 'Hapus satu digit' : 'Angka $label',
      child: Container(
        height: 58,
        decoration: BoxDecoration(
          color: isBackspace ? BussnColors.surfaceInput : BussnColors.surface,
          borderRadius: BussnRadius.tileAll,
          border: Border.all(color: BussnColors.border, width: 1.2),
          boxShadow: BussnShadows.tile,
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
    );
  }
}

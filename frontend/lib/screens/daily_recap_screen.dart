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
import '../widgets/money_field.dart';
import '../widgets/receipt_card.dart';

/// Layar Rekap Harian (PRD B2-02) terhubung ke TransactionRepository via Riverpod.
class DailyRecapScreen extends ConsumerStatefulWidget {
  const DailyRecapScreen({super.key});

  @override
  ConsumerState<DailyRecapScreen> createState() => _DailyRecapScreenState();
}

class _DailyRecapScreenState extends ConsumerState<DailyRecapScreen> {
  final TextEditingController _totalCtrl =
      TextEditingController(text: BussnDummy.recapDefaultInput);
  final TextEditingController _noteCtrl =
      TextEditingController(text: 'Ramai sore hari setelah hujan reda');

  int _selectedDayIdx = 0;
  String _selectedChannel = 'Campuran';
  String? _error;
  bool _saved = false;
  int _saveReplayKey = 0;
  int _savedAddedAmount = 0;

  @override
  void dispose() {
    _totalCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveRecap() async {
    final entered = parseRupiah(_totalCtrl.text);
    if (entered <= 0) {
      setState(() => _error = 'Masukkan total penjualan harian lebih dari Rp0.');
      return;
    }
    BussnMotion.lightHaptic();

    final tx = await ref.read(bussnAppProvider.notifier).saveDailyRecap(
          enteredTotal: entered,
          dayLabel: BussnDummy.quickDateChoices[_selectedDayIdx],
          channel: _selectedChannel,
          note: _noteCtrl.text,
        );
    if (!mounted) return;

    setState(() {
      _error = null;
      _savedAddedAmount = tx.amount;
      _saved = true;
      _saveReplayKey++;
    });
  }

  ReceiptSample get _savedReceipt {
    final entered = formatRupiah(parseRupiah(_totalCtrl.text));
    return ReceiptSample(
      storeName: BussnDummy.dailyRecapSavedSample.storeName,
      dateTimeText: BussnDummy.quickDateChoices[_selectedDayIdx],
      receiptCode: BussnDummy.dailyRecapSavedSample.receiptCode,
      categoryTag: 'Usaha',
      items: [
        ReceiptLine('Total omzet harian', '1x', entered),
        ReceiptLine(
          'Selisih ditambahkan (anti ganda)',
          '1x',
          '+${formatRupiah(_savedAddedAmount)}',
        ),
      ],
      totalText: entered,
      paymentMethod: '$_selectedChannel • Rekap Harian',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: Text(_saved ? 'Rekap Tersimpan' : 'Rekap Harian'),
      ),
      body: BussnWarmCanvas(
        child: _saved ? _buildSavedView() : _buildFormView(),
      ),
    );
  }

  Widget _buildFormView() {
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
                // Penjelasan ramah
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(BussnSpacing.lg),
                  decoration: BoxDecoration(
                    color: BussnColors.primarySoft,
                    borderRadius: BussnRadius.tileAll,
                    border: Border.all(color: BussnColors.primaryPressed),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.fact_check_rounded,
                        size: 22,
                        color: BussnColors.textPrimary,
                      ),
                      const SizedBox(width: BussnSpacing.md),
                      Expanded(
                        child: Text(
                          'Lagi ramai dan belum sempat catat satu per satu? Cukup tulis total omzet hari ini agar catatanmu tidak bolong.',
                          style: BussnTypography.body14Medium,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: BussnSpacing.lg),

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
                      Text('Pilih hari', style: BussnTypography.body14Medium),
                      const SizedBox(height: BussnSpacing.xs),
                      Wrap(
                        spacing: BussnSpacing.sm,
                        runSpacing: BussnSpacing.xs,
                        children: [
                          for (int i = 0; i < 2; i++)
                            BussnChip(
                              label: BussnDummy.quickDateChoices[i],
                              selected: _selectedDayIdx == i,
                              onTap: () => setState(() => _selectedDayIdx = i),
                            ),
                        ],
                      ),
                      const SizedBox(height: BussnSpacing.lg),
                      MoneyField(
                        label: 'Total penjualan hari ini',
                        controller: _totalCtrl,
                        errorText: _error,
                        helperText:
                            'Rekap hanya menambah selisih positif dari penjualan yang sudah dicatat hari ini.',
                        onChanged: (_) => setState(() => _error = null),
                      ),
                      const SizedBox(height: BussnSpacing.md),

                      // Kartu info anti-hitung-ganda (terhubung ke omzet hari ini di state demo)
                      Builder(
                        builder: (context) {
                          final recorded = ref.watch(
                            bussnAppProvider.select((s) => s.todaySalesTotal),
                          );
                          final entered = parseRupiah(_totalCtrl.text);
                          final diff = entered > recorded ? entered - recorded : 0;
                          return Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(BussnSpacing.md),
                            decoration: BoxDecoration(
                              color: BussnColors.surface,
                              borderRadius: BussnRadius.inputAll,
                              border: Border.all(color: BussnColors.border),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Sudah tercatat hari ini',
                                        style: BussnTypography.caption12,
                                      ),
                                    ),
                                    Text(
                                      formatRupiah(recorded),
                                      style: BussnTypography.tabular(
                                        BussnTypography.body14Medium,
                                      ),
                                    ),
                                  ],
                                ),
                                const Padding(
                                  padding: EdgeInsets.symmetric(
                                    vertical: BussnSpacing.sm,
                                  ),
                                  child: Divider(),
                                ),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Selisih ditambahkan',
                                        style: BussnTypography.caption12.copyWith(
                                          color: BussnColors.scoreGreenText,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '+${formatRupiah(diff)}',
                                      style: BussnTypography.tabular(
                                        BussnTypography.body14Medium.copyWith(
                                          color: BussnColors.scoreGreenText,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),

                      const SizedBox(height: BussnSpacing.lg),

                      Text(
                        'Dominan pembayaran',
                        style: BussnTypography.body14Medium,
                      ),
                      const SizedBox(height: BussnSpacing.xs),
                      Wrap(
                        spacing: BussnSpacing.sm,
                        runSpacing: BussnSpacing.xs,
                        children: [
                          for (final ch in const ['Campuran', 'Tunai', 'QRIS'])
                            BussnChip(
                              label: ch,
                              selected: _selectedChannel == ch,
                              onTap: () =>
                                  setState(() => _selectedChannel = ch),
                            ),
                        ],
                      ),

                      const SizedBox(height: BussnSpacing.md),

                      Text(
                        'Catatan harian (opsional)',
                        style: BussnTypography.body14Medium,
                      ),
                      const SizedBox(height: BussnSpacing.sm),
                      TextFormField(
                        controller: _noteCtrl,
                        style: BussnTypography.body14,
                        decoration: const InputDecoration(
                          hintText: 'Contoh: Cuaca cerah, pesanan ramai',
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
            label: 'Simpan Rekap Harian',
            leadingIcon: Icons.check_rounded,
            onPressed: _saveRecap,
          ),
        ),
      ],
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
            label: 'Kembali ke Beranda',
            leadingIcon: Icons.home_outlined,
            onPressed: () => context.go('/beranda'),
          ),
        ],
      ),
    );
  }
}

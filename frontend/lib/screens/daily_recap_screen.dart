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
import '../widgets/hairline_group.dart';
import '../widgets/money_field.dart';
import '../widgets/receipt_card.dart';

/// Layar Rekap Harian dengan strip editorial Masuk/Keluar/Selisih dan form dalam HairlineGroup.
class DailyRecapScreen extends ConsumerStatefulWidget {
  const DailyRecapScreen({super.key});

  @override
  ConsumerState<DailyRecapScreen> createState() => _DailyRecapScreenState();
}

class _DailyRecapScreenState extends ConsumerState<DailyRecapScreen> {
  final TextEditingController _totalCtrl = TextEditingController(
    text: useDemoMode ? BussnDummy.recapDefaultInput : '',
  );
  final TextEditingController _noteCtrl = TextEditingController(
    text: useDemoMode ? 'Ramai sore hari setelah hujan reda' : '',
  );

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
        rays: BussnRays.bottomRight,
        child: _saved ? _buildSavedView() : _buildFormView(),
      ),
    );
  }

  Widget _buildFormView() {
    final appState = ref.watch(bussnAppProvider);
    final recordedIn = appState.todaySalesTotal;
    final recordedOut = appState.transactions
        .where((t) => !t.isIncome && t.isToday && t.tag != 'pribadi')
        .fold<int>(0, (s, t) => s + t.amount);
    final entered = parseRupiah(_totalCtrl.text);
    final diff = entered > recordedIn ? entered - recordedIn : 0;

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
                // Info ramah + ilustrasi buku kas 3D
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(BussnSpacing.lg),
                  decoration: BoxDecoration(
                    color: BussnColors.primarySoft,
                    borderRadius: BussnRadius.cardAll,
                    boxShadow: BussnShadows.keycap(
                      BussnColors.pastelLip,
                      pressed: true,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const BussnIllustration(
                        art: BussnArt.ledgerBook,
                        size: 52,
                      ),
                      const SizedBox(width: BussnSpacing.md),
                      Expanded(
                        child: Text(
                          'Lagi ramai dan belum sempat catat satu per satu? Tulis total omzet hari ini agar catatanmu tidak bolong.',
                          style: BussnTypography.body14Medium,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: BussnSpacing.lg),

                // Strip editorial Masuk / Keluar / Selisih ditambahkan
                HairlineGroup(
                  children: [
                    _RecapSummaryRow(
                      label: 'Masuk tercatat hari ini',
                      value: formatRupiah(recordedIn),
                    ),
                    _RecapSummaryRow(
                      label: 'Keluar tercatat hari ini',
                      value: formatRupiah(recordedOut),
                    ),
                    _RecapSummaryRow(
                      label: 'Selisih rekap ditambahkan',
                      value: '+${formatRupiah(diff)}',
                      valueColor: BussnColors.scoreGreenText,
                    ),
                  ],
                ),

                const SizedBox(height: BussnSpacing.lg),

                // Form rekap terkelompok rapi dalam HairlineGroup
                HairlineGroup(
                  backgroundColor: BussnColors.surfaceCard,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(BussnSpacing.lg),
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
                                  onTap: () =>
                                      setState(() => _selectedDayIdx = i),
                                ),
                            ],
                          ),
                          const SizedBox(height: BussnSpacing.lg),
                          MoneyField(
                            label: 'Total penjualan hari ini',
                            controller: _totalCtrl,
                            errorText: _error,
                            helperText:
                                'Rekap hanya menambah selisih positif agar tidak hitung ganda.',
                            onChanged: (_) => setState(() => _error = null),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(BussnSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Dominan pembayaran',
                            style: BussnTypography.body14Medium,
                          ),
                          const SizedBox(height: BussnSpacing.xs),
                          Wrap(
                            spacing: BussnSpacing.sm,
                            runSpacing: BussnSpacing.xs,
                            children: [
                              for (final ch in const [
                                'Campuran',
                                'Tunai',
                                'QRIS',
                              ])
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

class _RecapSummaryRow extends StatelessWidget {
  const _RecapSummaryRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: BussnSpacing.lg,
        vertical: BussnSpacing.md,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: BussnTypography.body14.copyWith(
                color: valueColor ?? BussnColors.textMuted,
                fontWeight:
                    valueColor != null ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: BussnSpacing.sm),
          Text(
            value,
            style: BussnTypography.tabular(
              BussnTypography.body14Medium.copyWith(
                color: valueColor ?? BussnColors.textPrimary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

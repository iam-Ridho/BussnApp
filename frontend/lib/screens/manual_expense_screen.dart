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
import '../widgets/money_field.dart';
import '../widgets/receipt_card.dart';

/// Layar Pengeluaran Manual dengan 10 kategori dalam grid 5×2 tile pastel,
/// kategori terpilih memakai keycap emas + pantul halus 1 kali.
class ManualExpenseScreen extends ConsumerStatefulWidget {
  const ManualExpenseScreen({super.key});

  @override
  ConsumerState<ManualExpenseScreen> createState() =>
      _ManualExpenseScreenState();
}

class _ManualExpenseScreenState extends ConsumerState<ManualExpenseScreen> {
  final TextEditingController _amountCtrl = TextEditingController(
    text: useDemoMode ? '145.000' : '',
  );
  final TextEditingController _noteCtrl = TextEditingController(
    text: useDemoMode ? 'Belanja bahan di pasar pagi' : '',
  );

  String _selectedCategoryCode = BussnDummy.expenseCategories.first.code;
  DateTime _selectedDate = DateTime.now();
  TransactionTag _selectedTag = TransactionTag.usaha;
  String? _amountError;
  bool _saved = false;
  int _saveReplayKey = 0;

  static const _shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String get _formattedSelectedDate {
    final now = DateTime.now();
    final datePart =
        '${_selectedDate.day} ${_shortMonths[_selectedDate.month - 1]} ${_selectedDate.year}';
    if (_isSameDay(_selectedDate, now)) return 'Hari ini • $datePart';
    if (_isSameDay(_selectedDate, now.subtract(const Duration(days: 1)))) {
      return 'Kemarin • $datePart';
    }
    return datePart;
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate.isAfter(now) ? now : _selectedDate,
      firstDate: DateTime(2020),
      lastDate: now,
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
    }
  }

  ExpenseCategorySample get _activeCategory {
    return BussnDummy.expenseCategories.firstWhere(
      (c) => c.code == _selectedCategoryCode,
      orElse: () => BussnDummy.expenseCategories.first,
    );
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final amount = parseRupiah(_amountCtrl.text);
    if (amount <= 0) {
      setState(() => _amountError = 'Isi nominal pengeluaran lebih dari Rp0.');
      return;
    }
    BussnMotion.lightHaptic();

    final dateLabel = _formattedSelectedDate;
    final note = _noteCtrl.text.trim().isEmpty
        ? 'Belanja ${_activeCategory.name}'
        : _noteCtrl.text.trim();

    final tx = AppTransaction(
      id: 'tx_exp_${DateTime.now().microsecondsSinceEpoch}',
      title: note,
      subtitle: '${_activeCategory.name} • Manual',
      dateText: dateLabel,
      amount: amount,
      isIncome: false,
      categoryCode: _activeCategory.code,
      tag: _selectedTag == TransactionTag.pribadi ? 'pribadi' : 'usaha',
      sourceLabel: 'Manual',
      isToday: _isSameDay(_selectedDate, DateTime.now()),
      occurredOn: _selectedDate,
    );
    await ref.read(bussnAppProvider.notifier).addTransaction(tx);
    if (!mounted) return;

    setState(() {
      _amountError = null;
      _saved = true;
      _saveReplayKey++;
    });
  }

  ReceiptSample get _savedReceipt {
    final nominal = 'Rp${_amountCtrl.text.trim()}';
    final note = _noteCtrl.text.trim().isEmpty
        ? 'Belanja ${_activeCategory.name}'
        : _noteCtrl.text.trim();
    return ReceiptSample(
      storeName: 'Pengeluaran • ${_activeCategory.name}',
      dateTimeText: _formattedSelectedDate,
      receiptCode: BussnDummy.manualExpenseSavedSample.receiptCode,
      categoryTag: _selectedTag.label,
      items: [ReceiptLine(note, '1x', nominal)],
      totalText: nominal,
      paymentMethod: 'Catat Manual',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: Text(_saved ? 'Pengeluaran Tersimpan' : 'Pengeluaran Manual'),
      ),
      body: BussnWarmCanvas(
        rays: BussnRays.topRight,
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
                // Kartu input nominal lembut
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
                      MoneyField(
                        label: 'Nominal pengeluaran',
                        controller: _amountCtrl,
                        errorText: _amountError,
                        helperText:
                            'Untuk belanja tanpa struk (mis. pasar tradisional).',
                        onChanged: (_) {
                          if (_amountError != null) {
                            setState(() => _amountError = null);
                          }
                        },
                      ),
                      const SizedBox(height: BussnSpacing.md),
                      Text('Tanggal', style: BussnTypography.body14Medium),
                      const SizedBox(height: BussnSpacing.xs),
                      BussnPressable(
                        onTap: _pickDate,
                        semanticLabel: 'Pilih tanggal pengeluaran',
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: BussnSpacing.md,
                            vertical: BussnSpacing.md - 2,
                          ),
                          decoration: BoxDecoration(
                            color: BussnColors.surface,
                            borderRadius: BussnRadius.inputAll,
                            border: Border.all(color: BussnColors.border),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.calendar_today_rounded,
                                size: 18,
                                color: BussnColors.textPrimary,
                              ),
                              const SizedBox(width: BussnSpacing.sm),
                              Expanded(
                                child: Text(
                                  _formattedSelectedDate,
                                  style: BussnTypography.body14Medium,
                                ),
                              ),
                              const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 20,
                                color: BussnColors.textMuted,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: BussnSpacing.xl),

                // 10 Kategori Pengeluaran grid 5×2 tile pastel (terpilih = keycap emas + pantul)
                Text(
                  'Pilih kategori (10 kategori)',
                  style: BussnTypography.title16,
                ),
                const SizedBox(height: BussnSpacing.xs),
                Text(
                  'Dipilih: ${_activeCategory.name} (${_activeCategory.group})',
                  style: BussnTypography.caption12.copyWith(fontSize: 13),
                ),
                const SizedBox(height: BussnSpacing.md),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final textScale =
                        MediaQuery.textScalerOf(context).scale(1.0);
                    final singleColumn =
                        constraints.maxWidth < 275 || textScale > 1.25;
                    final tileWidth = singleColumn
                        ? constraints.maxWidth
                        : (constraints.maxWidth - BussnSpacing.sm) / 2;

                    return Wrap(
                      spacing: BussnSpacing.sm,
                      runSpacing: BussnSpacing.sm,
                      children: [
                        for (final cat in BussnDummy.expenseCategories)
                          SizedBox(
                            width: tileWidth,
                            child: _ExpenseCategoryTile(
                              category: cat,
                              selected: _selectedCategoryCode == cat.code,
                              onTap: () => setState(
                                () => _selectedCategoryCode = cat.code,
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),

                const SizedBox(height: BussnSpacing.xl),

                // Tag & catatan singkat dalam kartu lembut
                Container(
                  padding: const EdgeInsets.all(BussnSpacing.lg),
                  decoration: BoxDecoration(
                    color: BussnColors.surface,
                    borderRadius: BussnRadius.cardAll,
                    boxShadow: BussnShadows.soft,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Tag transaksi', style: BussnTypography.body14Medium),
                      const SizedBox(height: BussnSpacing.xs),
                      Wrap(
                        spacing: BussnSpacing.sm,
                        runSpacing: BussnSpacing.xs,
                        children: [
                          TagChip(
                            tag: TransactionTag.usaha,
                            selected: _selectedTag == TransactionTag.usaha,
                            onTap: () => setState(
                              () => _selectedTag = TransactionTag.usaha,
                            ),
                          ),
                          TagChip(
                            tag: TransactionTag.pribadi,
                            selected: _selectedTag == TransactionTag.pribadi,
                            onTap: () => setState(
                              () => _selectedTag = TransactionTag.pribadi,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: BussnSpacing.md),
                      Text(
                        'Catatan singkat (opsional)',
                        style: BussnTypography.body14Medium,
                      ),
                      const SizedBox(height: BussnSpacing.sm),
                      TextFormField(
                        controller: _noteCtrl,
                        style: BussnTypography.body14,
                        decoration: const InputDecoration(
                          hintText: 'Contoh: Beli es batu & gula di pasar',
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
          child: BussnButton(
            label: 'Simpan Pengeluaran',
            leadingIcon: Icons.check_rounded,
            onPressed: _submit,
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
            label: 'Catat pengeluaran lagi',
            leadingIcon: Icons.add_rounded,
            onPressed: () => setState(() => _saved = false),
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

class _ExpenseCategoryTile extends StatelessWidget {
  const _ExpenseCategoryTile({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final ExpenseCategorySample category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final reduced = BussnMotion.isReduced(context);

    return BussnPressable(
      onTap: onTap,
      semanticLabel: 'Kategori ${category.name}',
      child: Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: AnimatedScale(
          scale: selected && !reduced ? 1.025 : 1.0,
          duration: BussnMotion.oneShot(context, 180),
          curve: Curves.easeOutBack,
          child: AnimatedContainer(
            duration: BussnMotion.duration(context, BussnMotion.pressDuration),
            constraints: const BoxConstraints(minHeight: 60),
            padding: const EdgeInsets.symmetric(
              horizontal: BussnSpacing.md,
              vertical: BussnSpacing.sm + 2,
            ),
            decoration: BoxDecoration(
              color: selected ? null : BussnColors.primarySoft.withValues(alpha: 0.55),
              gradient: selected ? BussnGradients.goldFace : null,
              borderRadius: BussnRadius.tileAll,
              border: Border.all(
                color: selected ? BussnColors.textPrimary : BussnColors.pastelLip.withValues(alpha: 0.45),
                width: selected ? 1.8 : 1.0,
              ),
              boxShadow: selected
                  ? BussnShadows.keycap(BussnColors.primaryLip)
                  : BussnShadows.keycap(BussnColors.creamLip, pressed: true),
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: selected
                        ? BussnColors.bgWarm
                        : BussnColors.surface.withValues(alpha: 0.85),
                    borderRadius: BussnRadius.chipAll,
                  ),
                  child: Icon(
                    category.icon,
                    size: 18,
                    color: BussnColors.textPrimary,
                  ),
                ),
                const SizedBox(width: BussnSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        category.name,
                        style: BussnTypography.caption12.copyWith(
                          color: BussnColors.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        category.group,
                        style: BussnTypography.caption12.copyWith(
                          fontSize: 11,
                          color: selected
                              ? BussnColors.textPrimary.withValues(alpha: 0.8)
                              : BussnColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

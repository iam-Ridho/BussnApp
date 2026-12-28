import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../domain/models/app_models.dart';
import '../state/app_providers.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';
import '../widgets/bussn_background.dart';
import '../widgets/bussn_bottom_nav.dart';
import '../widgets/bussn_button.dart';
import '../widgets/bussn_chip.dart';
import '../widgets/bussn_illustration.dart';
import '../widgets/empty_state.dart';
import '../widgets/hairline_group.dart';
import '../widgets/money_field.dart';

/// Layar Daftar Transaksi: baris dalam HairlineGroup dikelompokkan per tanggal,
/// nominal kanan sejajar `Row(Expanded, nominal)` tanpa turun baris, geser-hapus merah lembut.
class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({
    super.key,
    this.initialBulkMode = false,
  });

  final bool initialBulkMode;

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  String _activeFilter = 'Semua';
  bool _bulkMode = false;
  bool _previewEmpty = false;
  final Set<String> _selectedIds = <String>{};
  ScaffoldMessengerState? _messenger;

  static const _filters = [
    'Semua',
    'Penjualan',
    'Pengeluaran',
    'Usaha',
    'Pribadi',
    'Belum ditag',
  ];

  @override
  void initState() {
    super.initState();
    _bulkMode = widget.initialBulkMode;
    if (_bulkMode) {
      final items = ref.read(bussnAppProvider).transactions;
      for (final item in items) {
        if (item.tag == 'belum_ditag') _selectedIds.add(item.id);
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _messenger = ScaffoldMessenger.maybeOf(context);
  }

  @override
  void dispose() {
    final messenger = _messenger;
    if (messenger != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (messenger.mounted) {
          messenger.clearSnackBars();
        }
      });
    }
    super.dispose();
  }

  List<AppTransaction> _filterItems(List<AppTransaction> items) {
    if (_previewEmpty) return const [];
    return items.where((item) {
      switch (_activeFilter) {
        case 'Penjualan':
          return item.isIncome;
        case 'Pengeluaran':
          return !item.isIncome;
        case 'Usaha':
          return item.tag == 'usaha';
        case 'Pribadi':
          return item.tag == 'pribadi';
        case 'Belum ditag':
          return item.tag == 'belum_ditag';
        default:
          return true;
      }
    }).toList();
  }

  String _dateGroupKey(AppTransaction item) {
    if (item.isToday || item.dateText.toLowerCase().contains('hari ini')) {
      return 'Hari ini';
    }
    final parts = item.dateText.split('•');
    return parts.first.trim().isEmpty ? 'Lainnya' : parts.first.trim();
  }

  TransactionTag _toTag(String raw) {
    switch (raw) {
      case 'usaha':
        return TransactionTag.usaha;
      case 'pribadi':
        return TransactionTag.pribadi;
      default:
        return TransactionTag.belumDitag;
    }
  }

  void _showSnack(String msg, {VoidCallback? onUndo}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: BussnColors.darkAction,
          shape: RoundedRectangleBorder(borderRadius: BussnRadius.inputAll),
          content: Text(
            msg,
            style: BussnTypography.body14.copyWith(
              color: BussnColors.textOnDark,
            ),
          ),
          action: onUndo == null
              ? null
              : SnackBarAction(
                  label: 'Urungkan',
                  textColor: BussnColors.primary,
                  onPressed: onUndo,
                ),
        ),
      );
  }

  Future<void> _deleteItem(AppTransaction item, int originalIndex) async {
    setState(() => _selectedIds.remove(item.id));
    await ref.read(bussnAppProvider.notifier).deleteTransaction(item.id);
    if (!mounted) return;
    _showSnack(
      '"${item.title}" dihapus dari daftar.',
      onUndo: () {
        ref
            .read(bussnAppProvider.notifier)
            .restoreTransaction(item, originalIndex);
      },
    );
  }

  Future<void> _applyBulkTag(String targetTag, String label) async {
    if (_selectedIds.isEmpty) return;
    BussnMotion.lightHaptic();
    final ids = Set<String>.from(_selectedIds);
    final changedCount =
        await ref.read(bussnAppProvider.notifier).bulkUpdateTag(ids, targetTag);
    if (!mounted) return;
    setState(() {
      _selectedIds.clear();
      _bulkMode = false;
    });
    _showSnack('$changedCount transaksi ditandai sebagai $label.');
  }

  void _selectAllUntagged(List<AppTransaction> items) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    setState(() {
      _bulkMode = true;
      _selectedIds
        ..clear()
        ..addAll(
          items.where((e) => e.tag == 'belum_ditag').map((e) => e.id),
        );
    });
  }

  Future<void> _openEditTransactionSheet(
    AppTransaction item,
    int originalIndex,
  ) async {
    final titleCtrl = TextEditingController(text: item.title);
    final amountCtrl = TextEditingController(
      text: formatRupiah(item.amount, withPrefix: false),
    );
    String selectedTag = item.tag;
    String? errorMsg;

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
                      Text('Ubah Transaksi', style: BussnTypography.h3_20),
                      const SizedBox(height: BussnSpacing.xs),
                      Text(
                        '${item.sourceLabel} • ${item.dateText}',
                        style: BussnTypography.caption12,
                      ),
                      const SizedBox(height: BussnSpacing.md),
                      Text('Keterangan', style: BussnTypography.body14Medium),
                      const SizedBox(height: BussnSpacing.xs),
                      TextFormField(
                        controller: titleCtrl,
                        style: BussnTypography.body14Medium,
                        decoration: const InputDecoration(
                          hintText: 'Contoh: Belanja susu & gula',
                        ),
                      ),
                      const SizedBox(height: BussnSpacing.md),
                      MoneyField(
                        label: 'Nominal transaksi',
                        controller: amountCtrl,
                      ),
                      const SizedBox(height: BussnSpacing.md),
                      Text('Tag transaksi', style: BussnTypography.body14Medium),
                      const SizedBox(height: BussnSpacing.xs),
                      Wrap(
                        spacing: BussnSpacing.sm,
                        runSpacing: BussnSpacing.xs,
                        children: [
                          TagChip(
                            tag: TransactionTag.usaha,
                            selected: selectedTag == 'usaha',
                            onTap: () =>
                                setSheetState(() => selectedTag = 'usaha'),
                          ),
                          TagChip(
                            tag: TransactionTag.pribadi,
                            selected: selectedTag == 'pribadi',
                            onTap: () =>
                                setSheetState(() => selectedTag = 'pribadi'),
                          ),
                          TagChip(
                            tag: TransactionTag.belumDitag,
                            selected: selectedTag == 'belum_ditag',
                            onTap: () => setSheetState(
                              () => selectedTag = 'belum_ditag',
                            ),
                          ),
                        ],
                      ),
                      if (errorMsg != null) ...[
                        const SizedBox(height: BussnSpacing.sm),
                        Text(
                          errorMsg!,
                          style: BussnTypography.caption12.copyWith(
                            color: BussnColors.scoreRedText,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                      const SizedBox(height: BussnSpacing.lg),
                      BussnButton(
                        label: 'Simpan Perubahan',
                        leadingIcon: Icons.check_rounded,
                        onPressed: () async {
                          final cleanTitle = titleCtrl.text.trim();
                          final parsedAmount = parseRupiah(amountCtrl.text);
                          if (cleanTitle.isEmpty) {
                            setSheetState(
                              () =>
                                  errorMsg = 'Isi keterangan transaksi dulu ya.',
                            );
                            return;
                          }
                          if (parsedAmount <= 0) {
                            setSheetState(
                              () => errorMsg = 'Nominal harus lebih dari Rp0.',
                            );
                            return;
                          }
                          final updated = item.copyWith(
                            title: cleanTitle,
                            amount: parsedAmount,
                            tag: selectedTag,
                          );
                          await ref
                              .read(bussnAppProvider.notifier)
                              .updateTransaction(updated);
                          if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                          if (mounted) {
                            _showSnack('"${updated.title}" diperbarui.');
                          }
                        },
                      ),
                      const SizedBox(height: BussnSpacing.sm),
                      BussnButton(
                        label: 'Hapus Transaksi',
                        variant: BussnButtonVariant.secondaryDark,
                        leadingIcon: Icons.delete_outline_rounded,
                        onPressed: () async {
                          Navigator.of(sheetCtx).pop();
                          await _deleteItem(item, originalIndex);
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

    Future<void>.delayed(const Duration(milliseconds: 400), () {
      titleCtrl.dispose();
      amountCtrl.dispose();
    });
  }

  void _openCatatSheet() {
    showCatatPreviewSheet(
      context,
      onPickOption: (opt) {
        if (!mounted) return;
        switch (opt) {
          case 'Foto Struk Belanja':
            context.push('/catat/scan');
          case 'Penjualan Cepat':
            context.push('/catat/penjualan');
          case 'Pengeluaran Manual':
            context.push('/catat/pengeluaran');
          case 'Rekap Harian':
            context.push('/catat/rekap');
          case 'Impor Mutasi CSV':
            context.push('/catat/csv');
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(bussnAppProvider.select((s) => s.transactions));
    final visible = _filterItems(items);
    final untaggedCount = items.where((e) => e.tag == 'belum_ditag').length;

    // Kelompokkan transaksi berurutan per tanggal untuk HairlineGroup
    final grouped = <String, List<AppTransaction>>{};
    for (final tx in visible) {
      final key = _dateGroupKey(tx);
      grouped.putIfAbsent(key, () => <AppTransaction>[]).add(tx);
    }
    final groupEntries = grouped.entries.toList();

    return Scaffold(
      appBar: AppBar(
        leading: BussnPressable(
          onTap: () =>
              context.canPop() ? context.pop() : context.go('/beranda'),
          semanticLabel: 'Kembali',
          child: const SizedBox(
            width: BussnSpacing.touchMin,
            height: BussnSpacing.touchMin,
            child: Icon(
              Icons.arrow_back_rounded,
              color: BussnColors.textPrimary,
            ),
          ),
        ),
        title: Text(
          _bulkMode
              ? 'Tag Massal (${_selectedIds.length})'
              : 'Daftar Transaksi',
        ),
        actions: [
          BussnPressable(
            onTap: _openCatatSheet,
            semanticLabel: 'Tambah transaksi baru',
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: BussnSpacing.sm),
              child: Center(
                child: Icon(
                  Icons.add_circle_outline_rounded,
                  color: BussnColors.textPrimary,
                ),
              ),
            ),
          ),
          BussnPressable(
            onTap: () => context.push('/catat/csv'),
            semanticLabel: 'Buka impor mutasi CSV',
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: BussnSpacing.md),
              child: Center(
                child: Icon(
                  Icons.upload_file_rounded,
                  color: BussnColors.textPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
      body: BussnWarmCanvas(
        rays: BussnRays.topRight,
        child: Column(
          children: [
            // Bar atas ringkas: Tag massal + Cek kosong + filter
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: BussnSpacing.sm,
                    runSpacing: BussnSpacing.xs,
                    children: [
                      BussnChip(
                        label: _bulkMode
                            ? 'Selesai pilih'
                            : 'Tag massal ($untaggedCount belum ditag)',
                        icon: Icons.checklist_rounded,
                        selected: _bulkMode,
                        onTap: () {
                          ScaffoldMessenger.of(context).hideCurrentSnackBar();
                          setState(() {
                            _bulkMode = !_bulkMode;
                            if (!_bulkMode) _selectedIds.clear();
                          });
                        },
                      ),
                      if (_bulkMode && untaggedCount > 0)
                        BussnChip(
                          label: 'Pilih semua belum ditag',
                          icon: Icons.select_all_rounded,
                          onTap: () => _selectAllUntagged(items),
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
                  const SizedBox(height: BussnSpacing.sm),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final f in _filters)
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            BussnMotion.lightHaptic();
                            setState(() => _activeFilter = f);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: BussnSpacing.md,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: _activeFilter == f
                                  ? BussnColors.darkAction
                                  : BussnColors.surface,
                              borderRadius: BussnRadius.pillAll,
                              border: Border.all(
                                color: _activeFilter == f
                                    ? BussnColors.darkAction
                                    : BussnColors.border,
                              ),
                            ),
                            child: Text(
                              f,
                              style: BussnTypography.caption12.copyWith(
                                color: _activeFilter == f
                                    ? BussnColors.textOnDark
                                    : BussnColors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),

            if (visible.isNotEmpty && !_bulkMode)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  BussnSpacing.page,
                  BussnSpacing.sm,
                  BussnSpacing.page,
                  0,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.swipe_left_outlined,
                      size: 16,
                      color: BussnColors.textMuted,
                    ),
                    const SizedBox(width: BussnSpacing.xs),
                    Expanded(
                      child: Text(
                        'Ketuk baris untuk ubah, atau geser ke kiri untuk menghapus.',
                        style: BussnTypography.caption12,
                      ),
                    ),
                  ],
                ),
              ),

            Expanded(
              child: visible.isEmpty
                  ? SingleChildScrollView(
                      padding: const EdgeInsets.all(BussnSpacing.page),
                      child: EmptyState(
                        art: BussnArt.ledgerBook,
                        title: 'Belum ada transaksi di sini',
                        message: _previewEmpty || items.isEmpty
                            ? 'Catatan pemasukan dan pengeluaranmu akan muncul rapi begitu kamu mulai mencatat.'
                            : 'Tidak ada transaksi untuk filter "$_activeFilter".',
                        actionLabel: _previewEmpty
                            ? 'Tampilkan contoh transaksi'
                            : 'Catat transaksi baru',
                        onAction: () {
                          if (_previewEmpty) {
                            setState(() => _previewEmpty = false);
                          } else {
                            _openCatatSheet();
                          }
                        },
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                        BussnSpacing.page,
                        BussnSpacing.md,
                        BussnSpacing.page,
                        BussnSpacing.xl,
                      ),
                      itemCount: groupEntries.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: BussnSpacing.lg),
                      itemBuilder: (context, gIdx) {
                        final group = groupEntries[gIdx];
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(
                                left: 4,
                                bottom: BussnSpacing.sm,
                              ),
                              child: Text(
                                group.key,
                                style: BussnTypography.caption12.copyWith(
                                  color: BussnColors.textMuted,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ),
                            HairlineGroup(
                              children: [
                                for (final item in group.value)
                                  _buildLedgerRow(
                                    item,
                                    items.indexWhere((e) => e.id == item.id),
                                  ),
                              ],
                            ),
                          ],
                        );
                      },
                    ),
            ),

            if (_bulkMode)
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
                      child: BussnButton(
                        label: 'Tandai Usaha',
                        leadingIcon: Icons.storefront_rounded,
                        onPressed: _selectedIds.isEmpty
                            ? null
                            : () => _applyBulkTag('usaha', 'Usaha'),
                      ),
                    ),
                    const SizedBox(width: BussnSpacing.md),
                    Expanded(
                      child: BussnButton(
                        label: 'Tandai Pribadi',
                        variant: BussnButtonVariant.secondaryDark,
                        leadingIcon: Icons.person_outline_rounded,
                        onPressed: _selectedIds.isEmpty
                            ? null
                            : () => _applyBulkTag('pribadi', 'Pribadi'),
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

  Widget _buildLedgerRow(AppTransaction item, int origIndex) {
    final selected = _selectedIds.contains(item.id);
    final row = _TransactionLedgerRow(
      item: item,
      tag: _toTag(item.tag),
      bulkMode: _bulkMode,
      selected: selected,
      onTap: () {
        if (_bulkMode) {
          setState(() {
            if (selected) {
              _selectedIds.remove(item.id);
            } else {
              _selectedIds.add(item.id);
            }
          });
        } else {
          _openEditTransactionSheet(item, origIndex < 0 ? 0 : origIndex);
        }
      },
    );

    if (_bulkMode) return row;

    return Dismissible(
      key: ValueKey('tx_dismiss_${item.id}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => _deleteItem(item, origIndex < 0 ? 0 : origIndex),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: BussnSpacing.lg),
        color: BussnColors.scoreRedBg,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.delete_outline_rounded,
              color: BussnColors.scoreRedText,
            ),
            const SizedBox(width: BussnSpacing.xs),
            Text(
              'Hapus',
              style: BussnTypography.body14Medium.copyWith(
                color: BussnColors.scoreRedText,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
      child: row,
    );
  }
}

/// Baris transaksi sejajar presisi: `Row(Expanded(info), nominal kanan)` — tidak pernah jatuh ke baris 2!
class _TransactionLedgerRow extends StatelessWidget {
  const _TransactionLedgerRow({
    required this.item,
    required this.tag,
    required this.bulkMode,
    required this.selected,
    required this.onTap,
  });

  final AppTransaction item;
  final TransactionTag tag;
  final bool bulkMode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return BussnPressable(
      onTap: onTap,
      pressDepth: 1.0,
      semanticLabel: '${item.title}, ${item.amountText}, tag ${tag.label}',
      child: Container(
        color: selected ? BussnColors.primarySoft.withValues(alpha: 0.45) : null,
        padding: const EdgeInsets.symmetric(
          horizontal: BussnSpacing.lg,
          vertical: BussnSpacing.md,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (bulkMode) ...[
              Padding(
                padding: const EdgeInsets.only(top: 4, right: BussnSpacing.sm),
                child: Icon(
                  selected
                      ? Icons.check_box_rounded
                      : Icons.check_box_outline_blank_rounded,
                  color: BussnColors.textPrimary,
                ),
              ),
            ] else ...[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: item.isIncome
                      ? BussnColors.scoreGreenBg
                      : BussnColors.primarySoft,
                  borderRadius: BussnRadius.chipAll,
                ),
                child: Icon(
                  item.isIncome
                      ? Icons.arrow_downward_rounded
                      : Icons.arrow_upward_rounded,
                  size: 19,
                  color: item.isIncome
                      ? BussnColors.scoreGreenText
                      : BussnColors.textPrimary,
                ),
              ),
              const SizedBox(width: BussnSpacing.md),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          item.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: BussnTypography.body14Medium.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: BussnSpacing.sm),
                      Text(
                        item.amountText,
                        textAlign: TextAlign.end,
                        style: BussnTypography.tabular(
                          BussnTypography.body14Medium.copyWith(
                            color: item.isIncome
                                ? BussnColors.scoreGreenText
                                : BussnColors.textPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${item.subtitle} • ${item.dateText}',
                    style: BussnTypography.caption12,
                  ),
                  const SizedBox(height: BussnSpacing.xs + 2),
                  Wrap(
                    spacing: BussnSpacing.xs + 2,
                    runSpacing: BussnSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      TagChip(tag: tag),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: BussnSpacing.sm,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: BussnColors.bgWarm,
                          borderRadius: BussnRadius.pillAll,
                        ),
                        child: Text(
                          item.sourceLabel,
                          style: BussnTypography.caption12.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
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

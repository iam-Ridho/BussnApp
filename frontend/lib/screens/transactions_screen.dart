import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../data/dummy.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';
import '../widgets/bussn_background.dart';
import '../widgets/bussn_bottom_nav.dart';
import '../widgets/bussn_button.dart';
import '../widgets/bussn_chip.dart';
import '../widgets/empty_state.dart';

/// Layar Daftar Transaksi (TASK_3.md langkah 5):
/// filter jenis & tag, geser ke kiri untuk hapus (+ urungkan), mode Tag Massal (PRD B2-05),
/// dan keadaan kosong memakai EmptyState Task 1.
class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({
    super.key,
    this.initialBulkMode = false,
  });

  final bool initialBulkMode;

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  late List<TransactionListSample> _items;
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
    _items = List<TransactionListSample>.from(BussnDummyData3B.transactions);
    _bulkMode = widget.initialBulkMode;
    if (_bulkMode) {
      for (final item in _items) {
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

  int get _untaggedCount =>
      _items.where((e) => e.tag == 'belum_ditag').length;

  List<TransactionListSample> get _filteredItems {
    if (_previewEmpty) return const [];
    return _items.where((item) {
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

  void _deleteItem(TransactionListSample item) {
    final removedIdx = _items.indexWhere((e) => e.id == item.id);
    if (removedIdx < 0) return;
    setState(() {
      _items.removeAt(removedIdx);
      _selectedIds.remove(item.id);
    });
    _showSnack(
      '"${item.title}" dihapus dari daftar.',
      onUndo: () {
        if (!mounted) return;
        setState(() {
          _items.insert(removedIdx.clamp(0, _items.length), item);
        });
      },
    );
  }

  void _applyBulkTag(String targetTag, String label) {
    if (_selectedIds.isEmpty) return;
    BussnMotion.lightHaptic();
    final changedCount = _selectedIds.length;
    setState(() {
      _items = _items.map((item) {
        if (_selectedIds.contains(item.id)) {
          return item.copyWith(tag: targetTag);
        }
        return item;
      }).toList();
      _selectedIds.clear();
      _bulkMode = false;
    });
    _showSnack('$changedCount transaksi ditandai sebagai $label.');
  }

  void _selectAllUntagged() {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    setState(() {
      _bulkMode = true;
      _selectedIds
        ..clear()
        ..addAll(
          _items.where((e) => e.tag == 'belum_ditag').map((e) => e.id),
        );
    });
  }

  @override
  Widget build(BuildContext context) {
    final visible = _filteredItems;

    return Scaffold(
      appBar: AppBar(
        title: Text(_bulkMode ? 'Tag Massal (${_selectedIds.length})' : 'Daftar Transaksi'),
        actions: [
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
        child: Column(
          children: [
            // Bar atas: tombol Tag Massal + pengalih pratinjau kosong + filter chip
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
                      BussnChip(
                        label: _bulkMode
                            ? 'Selesai pilih'
                            : 'Tag massal ($_untaggedCount belum ditag)',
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
                      if (_bulkMode && _untaggedCount > 0)
                        BussnChip(
                          label: 'Pilih semua belum ditag',
                          icon: Icons.select_all_rounded,
                          onTap: _selectAllUntagged,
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
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final f in _filters) ...[
                          BussnChip(
                            label: f,
                            selected: _activeFilter == f,
                            onTap: () => setState(() => _activeFilter = f),
                          ),
                          const SizedBox(width: BussnSpacing.xs + 2),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Petunjuk singkat geser hapus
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
                        'Geser kartu ke kiri untuk menghapus catatan.',
                        style: BussnTypography.caption12,
                      ),
                    ),
                  ],
                ),
              ),

            // Daftar transaksi atau EmptyState
            Expanded(
              child: visible.isEmpty
                  ? SingleChildScrollView(
                      padding: const EdgeInsets.all(BussnSpacing.page),
                      child: EmptyState(
                        title: 'Belum ada transaksi di sini',
                        message: _previewEmpty || _items.isEmpty
                            ? 'Catatan pemasukan dan pengeluaranmu akan muncul rapi begitu kamu mulai mencatat.'
                            : 'Tidak ada transaksi untuk filter "$_activeFilter".',
                        actionLabel: _previewEmpty
                            ? 'Tampilkan contoh transaksi'
                            : 'Catat transaksi baru',
                        onAction: () {
                          if (_previewEmpty) {
                            setState(() => _previewEmpty = false);
                          } else {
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
                      itemCount: visible.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: BussnSpacing.sm + 2),
                      itemBuilder: (context, index) {
                        final item = visible[index];
                        final selected = _selectedIds.contains(item.id);
                        final card = BussnStaggeredEnter(
                          index: index,
                          child: _TransactionTile(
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
                                _showSnack(
                                  '${item.title} (${item.amountText}) • ${item.sourceLabel}',
                                );
                              }
                            },
                          ),
                        );

                        if (_bulkMode) return card;

                        return Dismissible(
                          key: ValueKey('tx_dismiss_${item.id}'),
                          direction: DismissDirection.endToStart,
                          onDismissed: (_) => _deleteItem(item),
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.symmetric(
                              horizontal: BussnSpacing.lg,
                            ),
                            decoration: BoxDecoration(
                              color: BussnColors.scoreRedBg,
                              borderRadius: BussnRadius.tileAll,
                              border: Border.all(color: BussnColors.scoreRed),
                            ),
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
                                  ),
                                ),
                              ],
                            ),
                          ),
                          child: card,
                        );
                      },
                    ),
            ),

            // Bilah aksi bawah saat mode Tag Massal aktif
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
                  border: Border(top: BorderSide(color: BussnColors.border)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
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
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  const _TransactionTile({
    required this.item,
    required this.tag,
    required this.bulkMode,
    required this.selected,
    required this.onTap,
  });

  final TransactionListSample item;
  final TransactionTag tag;
  final bool bulkMode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return BussnPressable(
      onTap: onTap,
      semanticLabel: '${item.title}, ${item.amountText}, tag ${tag.label}',
      child: Container(
        padding: const EdgeInsets.all(BussnSpacing.md),
        decoration: BoxDecoration(
          color: selected ? BussnColors.primarySoft : BussnColors.surfaceCard,
          borderRadius: BussnRadius.tileAll,
          border: Border.all(
            color: selected ? BussnColors.primaryPressed : BussnColors.border,
            width: selected ? 1.6 : 1.0,
          ),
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
                width: 40,
                height: 40,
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
                  size: 20,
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
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      spacing: BussnSpacing.sm,
                      runSpacing: BussnSpacing.xs,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          item.title,
                          style: BussnTypography.body14Medium,
                        ),
                        Text(
                          item.amountText,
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
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${item.subtitle} • ${item.dateText}',
                    style: BussnTypography.caption12,
                  ),
                  const SizedBox(height: BussnSpacing.sm),
                  Wrap(
                    spacing: BussnSpacing.xs + 2,
                    runSpacing: BussnSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      TagChip(tag: tag),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: BussnSpacing.sm,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: BussnColors.surface,
                          borderRadius: BussnRadius.pillAll,
                          border: Border.all(color: BussnColors.border),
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

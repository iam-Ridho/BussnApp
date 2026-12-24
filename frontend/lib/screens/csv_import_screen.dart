import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../data/dummy.dart';
import '../state/app_providers.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';
import '../widgets/bussn_background.dart';
import '../widgets/bussn_button.dart';
import '../widgets/bussn_chip.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_banner_card.dart';

enum CsvPreviewState { normal, galatFormat, kosong, tersimpan }

/// Layar Pratinjau Impor Mutasi CSV terhubung ke TransactionRepository via Riverpod.
class CsvImportScreen extends ConsumerStatefulWidget {
  const CsvImportScreen({super.key});

  @override
  ConsumerState<CsvImportScreen> createState() => _CsvImportScreenState();
}

class _CsvImportScreenState extends ConsumerState<CsvImportScreen> {
  CsvPreviewState _state = CsvPreviewState.normal;
  bool _importing = false;
  int _importedCount = 3;

  Future<void> _runImport() async {
    if (_importing) return;
    BussnMotion.lightHaptic();
    setState(() => _importing = true);
    final count = await ref.read(bussnAppProvider.notifier).commitCsvImport();
    if (!mounted) return;
    setState(() {
      _importing = false;
      _importedCount = count;
      _state = CsvPreviewState.tersimpan;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Impor Mutasi CSV')),
      body: BussnWarmCanvas(
        child: Column(
          children: [
            // Pengalih keadaan tampilan (Normal / Galat CSV / Kosong)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: BussnSpacing.page,
                vertical: BussnSpacing.md,
              ),
              decoration: const BoxDecoration(
                color: BussnColors.surfaceNav,
                border: Border(bottom: BorderSide(color: BussnColors.border)),
              ),
              child: Wrap(
                spacing: BussnSpacing.sm,
                runSpacing: BussnSpacing.xs,
                children: [
                  BussnChip(
                    label: 'Pratinjau CSV',
                    selected: _state == CsvPreviewState.normal,
                    onTap: () =>
                        setState(() => _state = CsvPreviewState.normal),
                  ),
                  BussnChip(
                    label: 'Galat format',
                    icon: Icons.error_outline_rounded,
                    selected: _state == CsvPreviewState.galatFormat,
                    onTap: () =>
                        setState(() => _state = CsvPreviewState.galatFormat),
                  ),
                  BussnChip(
                    label: 'Kosong',
                    icon: Icons.inbox_outlined,
                    selected: _state == CsvPreviewState.kosong,
                    onTap: () =>
                        setState(() => _state = CsvPreviewState.kosong),
                  ),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  BussnSpacing.page,
                  BussnSpacing.lg,
                  BussnSpacing.page,
                  BussnSpacing.xl,
                ),
                child: _buildBody(),
              ),
            ),

            if (_state == CsvPreviewState.normal)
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
                  label: 'Impor 3 baris belum tercatat',
                  isLoading: _importing,
                  leadingIcon: Icons.download_done_rounded,
                  onPressed: _importing ? null : _runImport,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    switch (_state) {
      case CsvPreviewState.kosong:
        return EmptyState(
          title: 'Belum ada file mutasi dipilih',
          message:
              'Pilih file mutasi rekening berformat CSV UTF-8 (maks 5 MB) agar transaksi non-tunai masuk otomatis.',
          actionLabel: 'Muat contoh file CSV',
          onAction: () => setState(() => _state = CsvPreviewState.normal),
        );

      case CsvPreviewState.galatFormat:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ErrorBannerCard(
              title: 'Format CSV belum sesuai',
              message:
                  'Kolom wajib "debit" dan "kredit" tidak ditemukan di file mutasi_bank_lama.csv. Tidak ada data yang disimpan.',
              emphasisText:
                  'Pastikan file memakai UTF-8 dengan kolom tanggal, deskripsi, debit, dan kredit.',
              retryLabel: 'Pilih file CSV lain',
              onRetry: () => setState(() => _state = CsvPreviewState.normal),
            ),
          ],
        );

      case CsvPreviewState.tersimpan:
        return Container(
          padding: const EdgeInsets.all(BussnSpacing.page),
          decoration: BoxDecoration(
            color: BussnColors.surfaceCard,
            borderRadius: BussnRadius.cardAll,
            border: Border.all(color: BussnColors.scoreGreen, width: 1.4),
            boxShadow: BussnShadows.card,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: BussnColors.scoreGreenBg,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_circle_rounded,
                      color: BussnColors.scoreGreenText,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: BussnSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$_importedCount baris mutasi masuk!',
                          style: BussnTypography.title16,
                        ),
                        Text(
                          'Baris baru berstatus "Belum ditag" agar tidak tercampur uang pribadi.',
                          style: BussnTypography.caption12,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: BussnSpacing.lg),
              BussnButton(
                label: 'Beri tag massal sekarang',
                trailingIcon: Icons.arrow_forward_rounded,
                onPressed: () => context.push('/transaksi?tagMassal=1'),
              ),
              const SizedBox(height: BussnSpacing.sm),
              BussnButton(
                label: 'Kembali ke Beranda',
                variant: BussnButtonVariant.secondaryCream,
                onPressed: () => context.go('/beranda'),
              ),
            ],
          ),
        );

      case CsvPreviewState.normal:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Info file CSV terpilih
            Container(
              padding: const EdgeInsets.all(BussnSpacing.lg),
              decoration: BoxDecoration(
                color: BussnColors.surfaceCard,
                borderRadius: BussnRadius.tileAll,
                border: Border.all(color: BussnColors.border),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: BussnColors.primarySoft,
                      borderRadius: BussnRadius.chipAll,
                    ),
                    child: const Icon(
                      Icons.table_chart_outlined,
                      color: BussnColors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: BussnSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          BussnDummyData3B.csvFileName,
                          style: BussnTypography.body14Medium,
                        ),
                        Text(
                          BussnDummyData3B.csvFileMeta,
                          style: BussnTypography.caption12,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: BussnSpacing.md),

            // Ringkasan 3 status baris (statis dari dummy)
            Wrap(
              spacing: BussnSpacing.sm,
              runSpacing: BussnSpacing.xs,
              children: const [
                _CsvStatusSummaryPill(
                  label: '1 Cocok',
                  bg: BussnColors.scoreGreenBg,
                  fg: BussnColors.scoreGreenText,
                  icon: Icons.check_circle_outline_rounded,
                ),
                _CsvStatusSummaryPill(
                  label: '3 Belum tercatat',
                  bg: BussnColors.scoreYellowBg,
                  fg: BussnColors.scoreYellowText,
                  icon: Icons.fiber_new_rounded,
                ),
                _CsvStatusSummaryPill(
                  label: '1 Duplikat',
                  bg: BussnColors.scoreRedBg,
                  fg: BussnColors.scoreRedText,
                  icon: Icons.copy_all_rounded,
                ),
              ],
            ),

            const SizedBox(height: BussnSpacing.lg),
            Text('Pratinjau baris mutasi', style: BussnTypography.title16),
            const SizedBox(height: BussnSpacing.xs),
            Text(
              'Hanya baris "Belum tercatat" yang akan ditambahkan sebagai Belum ditag.',
              style: BussnTypography.caption12,
            ),
            const SizedBox(height: BussnSpacing.md),

            for (int i = 0; i < BussnDummyData3B.csvRows.length; i++) ...[
              BussnStaggeredEnter(
                index: i,
                child: _CsvPreviewRowCard(row: BussnDummyData3B.csvRows[i]),
              ),
              const SizedBox(height: BussnSpacing.sm),
            ],
          ],
        );
    }
  }
}

class _CsvStatusSummaryPill extends StatelessWidget {
  const _CsvStatusSummaryPill({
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
        horizontal: BussnSpacing.md,
        vertical: BussnSpacing.xs + 2,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BussnRadius.pillAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: fg),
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

class _CsvPreviewRowCard extends StatelessWidget {
  const _CsvPreviewRowCard({required this.row});

  final CsvRowSample row;

  @override
  Widget build(BuildContext context) {
    final (String label, Color bg, Color fg, IconData icon) = switch (row.status) {
      CsvRowStatus.cocok => (
        'Cocok (sudah ada)',
        BussnColors.scoreGreenBg,
        BussnColors.scoreGreenText,
        Icons.check_circle_rounded,
      ),
      CsvRowStatus.belumTercatat => (
        'Belum tercatat',
        BussnColors.scoreYellowBg,
        BussnColors.scoreYellowText,
        Icons.add_circle_outline_rounded,
      ),
      CsvRowStatus.duplikat => (
        'Duplikat (dilewati)',
        BussnColors.scoreRedBg,
        BussnColors.scoreRedText,
        Icons.block_rounded,
      ),
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(BussnSpacing.md),
      decoration: BoxDecoration(
        color: row.status == CsvRowStatus.belumTercatat
            ? BussnColors.surface
            : BussnColors.surfaceCard,
        borderRadius: BussnRadius.tileAll,
        border: Border.all(
          color: row.status == CsvRowStatus.belumTercatat
              ? BussnColors.primaryPressed
              : BussnColors.border,
        ),
      ),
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
                Text(row.dateText, style: BussnTypography.caption12),
                Text(
                  row.amountText,
                  style: BussnTypography.tabular(
                    BussnTypography.body14Medium.copyWith(
                      color: row.isCredit
                          ? BussnColors.scoreGreenText
                          : BussnColors.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: BussnSpacing.xs),
          Text(row.description, style: BussnTypography.body14Medium),
          const SizedBox(height: BussnSpacing.sm),
          Wrap(
            spacing: BussnSpacing.sm,
            runSpacing: BussnSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _CsvStatusSummaryPill(
                label: label,
                bg: bg,
                fg: fg,
                icon: icon,
              ),
              if (row.status == CsvRowStatus.belumTercatat)
                const TagChip(tag: TransactionTag.belumDitag),
            ],
          ),
        ],
      ),
    );
  }
}

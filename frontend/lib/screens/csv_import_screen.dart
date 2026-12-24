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
import '../widgets/bussn_illustration.dart';
import '../widgets/celebration_burst.dart';
import '../widgets/demo_mode_bar.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_banner_card.dart';
import '../widgets/hairline_group.dart';

enum CsvPreviewState { normal, galatFormat, kosong, tersimpan }

/// Layar Pratinjau Impor Mutasi CSV dengan baris HairlineGroup, titik status,
/// pil ringkasan, dan DemoModeBar ramping.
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
    final modeIdx = switch (_state) {
      CsvPreviewState.normal || CsvPreviewState.tersimpan => 0,
      CsvPreviewState.galatFormat => 1,
      CsvPreviewState.kosong => 2,
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Impor Mutasi CSV')),
      body: BussnWarmCanvas(
        rays: BussnRays.topLeft,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                BussnSpacing.page,
                BussnSpacing.sm,
                BussnSpacing.page,
                BussnSpacing.sm,
              ),
              child: DemoModeBar(
                options: const ['Pratinjau CSV', 'Galat format', 'Kosong'],
                selectedIndex: modeIdx,
                onSelect: (i) {
                  const states = [
                    CsvPreviewState.normal,
                    CsvPreviewState.galatFormat,
                    CsvPreviewState.kosong,
                  ];
                  setState(() => _state = states[i]);
                },
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  BussnSpacing.page,
                  BussnSpacing.md,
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
                  border: Border(top: BorderSide(color: BussnColors.hairline)),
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
          art: BussnArt.spreadsheet,
          title: 'Belum ada file mutasi dipilih',
          message:
              'Pilih file mutasi rekening berformat CSV UTF-8 (maks 5 MB) agar transaksi non-tunai masuk otomatis.',
          actionLabel: 'Muat contoh file CSV',
          onAction: () => setState(() => _state = CsvPreviewState.normal),
        );

      case CsvPreviewState.galatFormat:
        return ErrorBannerCard(
          title: 'Format CSV belum sesuai',
          message:
              'Kolom wajib "debit" dan "kredit" tidak ditemukan di file mutasi_bank_lama.csv. Tidak ada data yang disimpan.',
          emphasisText:
              'Pastikan file memakai UTF-8 dengan kolom tanggal, deskripsi, debit, dan kredit.',
          retryLabel: 'Pilih file CSV lain',
          onRetry: () => setState(() => _state = CsvPreviewState.normal),
        );

      case CsvPreviewState.tersimpan:
        return Container(
          padding: const EdgeInsets.all(BussnSpacing.page),
          decoration: BoxDecoration(
            color: BussnColors.surface,
            borderRadius: BussnRadius.cardAll,
            boxShadow: BussnShadows.soft,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const CelebrationBurst(size: 52),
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
            Container(
              padding: const EdgeInsets.all(BussnSpacing.lg),
              decoration: BoxDecoration(
                color: BussnColors.surfaceCard,
                borderRadius: BussnRadius.cardAll,
                boxShadow: BussnShadows.soft,
              ),
              child: Row(
                children: [
                  const BussnIllustration(
                    art: BussnArt.spreadsheet,
                    size: 48,
                  ),
                  const SizedBox(width: BussnSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          BussnDummyData3B.csvFileName,
                          style: BussnTypography.body14Medium.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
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

            const Wrap(
              spacing: BussnSpacing.sm,
              runSpacing: BussnSpacing.xs,
              children: [
                _CsvStatusSummaryPill(
                  label: '1 Cocok',
                  bg: BussnColors.scoreGreenBg,
                  fg: BussnColors.scoreGreenText,
                  dotColor: BussnColors.scoreGreen,
                ),
                _CsvStatusSummaryPill(
                  label: '3 Belum tercatat',
                  bg: BussnColors.scoreYellowBg,
                  fg: BussnColors.scoreYellowText,
                  dotColor: BussnColors.primaryPressed,
                ),
                _CsvStatusSummaryPill(
                  label: '1 Duplikat',
                  bg: BussnColors.scoreRedBg,
                  fg: BussnColors.scoreRedText,
                  dotColor: BussnColors.scoreRed,
                ),
              ],
            ),

            const SizedBox(height: BussnSpacing.lg),
            Text('Pratinjau baris mutasi', style: BussnTypography.title16),
            const SizedBox(height: 2),
            Text(
              'Hanya baris "Belum tercatat" yang ditambahkan sebagai Belum ditag.',
              style: BussnTypography.caption12,
            ),
            const SizedBox(height: BussnSpacing.md),

            // Baris pratinjau CSV rapi dalam satu HairlineGroup
            HairlineGroup(
              children: [
                for (final row in BussnDummyData3B.csvRows)
                  _CsvPreviewLedgerRow(row: row),
              ],
            ),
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
    required this.dotColor,
  });

  final String label;
  final Color bg;
  final Color fg;
  final Color dotColor;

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
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: BussnSpacing.xs + 2),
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

class _CsvPreviewLedgerRow extends StatelessWidget {
  const _CsvPreviewLedgerRow({required this.row});

  final CsvRowSample row;

  @override
  Widget build(BuildContext context) {
    final (String label, Color bg, Color fg, Color dot) = switch (row.status) {
      CsvRowStatus.cocok => (
        'Cocok (sudah ada)',
        BussnColors.scoreGreenBg,
        BussnColors.scoreGreenText,
        BussnColors.scoreGreen,
      ),
      CsvRowStatus.belumTercatat => (
        'Belum tercatat',
        BussnColors.scoreYellowBg,
        BussnColors.scoreYellowText,
        BussnColors.primaryPressed,
      ),
      CsvRowStatus.duplikat => (
        'Duplikat (dilewati)',
        BussnColors.scoreRedBg,
        BussnColors.scoreRedText,
        BussnColors.scoreRed,
      ),
    };

    return Container(
      color: row.status == CsvRowStatus.belumTercatat
          ? BussnColors.yellowFieldBg.withValues(alpha: 0.25)
          : null,
      padding: const EdgeInsets.symmetric(
        horizontal: BussnSpacing.lg,
        vertical: BussnSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: dot,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              const SizedBox(width: BussnSpacing.sm + 2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row.description,
                      style: BussnTypography.body14Medium.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(row.dateText, style: BussnTypography.caption12),
                  ],
                ),
              ),
              const SizedBox(width: BussnSpacing.sm),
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
          const SizedBox(height: BussnSpacing.sm),
          Padding(
            padding: const EdgeInsets.only(left: 19),
            child: Wrap(
              spacing: BussnSpacing.sm,
              runSpacing: BussnSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _CsvStatusSummaryPill(
                  label: label,
                  bg: bg,
                  fg: fg,
                  dotColor: dot,
                ),
                if (row.status == CsvRowStatus.belumTercatat)
                  const TagChip(tag: TransactionTag.belumDitag),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

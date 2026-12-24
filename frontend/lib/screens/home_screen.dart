import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../data/dummy.dart';
import '../domain/models/app_models.dart';
import '../state/app_providers.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';
import '../widgets/bussn_background.dart';
import '../widgets/bussn_bottom_nav.dart';
import '../widgets/bussn_button.dart';
import '../widgets/bussn_chip.dart';
import '../widgets/bussn_skeleton.dart';
import '../widgets/confidence_badge.dart';
import '../widgets/disclaimer_banner.dart';
import '../widgets/empty_state.dart';
import '../widgets/problem_card.dart';
import '../widgets/score_gauge.dart';

enum HomeViewMode { isi, hariPertama, memuat }

/// Layar Beranda BussnApp mengacu pada Screenshot 2026-12-23 201637.png & 201423.png.
/// Terhubung ke state Riverpod (profil usaha, omzet hari ini, skenario 3 tahap, & Action Plan).
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({
    super.key,
    this.initialMode = HomeViewMode.isi,
  });

  final HomeViewMode initialMode;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  HomeViewMode? _manualModeOverride;
  int _selectedNavIdx = 0;
  int _scoreReplayKey = 0;

  @override
  void initState() {
    super.initState();
    if (widget.initialMode != HomeViewMode.isi) {
      _manualModeOverride = widget.initialMode;
    }
  }

  HomeViewMode _effectiveMode(DemoScenario scenario) {
    if (_manualModeOverride != null) return _manualModeOverride!;
    if (scenario == DemoScenario.hariPertama) return HomeViewMode.hariPertama;
    return HomeViewMode.isi;
  }

  void _switchMode(HomeViewMode next) {
    setState(() {
      _manualModeOverride = next;
      if (next != HomeViewMode.memuat) {
        _scoreReplayKey++;
      }
    });
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: BussnColors.darkAction,
          shape: RoundedRectangleBorder(borderRadius: BussnRadius.inputAll),
          content: Text(
            message,
            style: BussnTypography.body14.copyWith(
              color: BussnColors.textOnDark,
            ),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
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
          default:
            _showSnack('Menu "$opt" dipilih.');
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = ref.watch(bussnAppProvider);
    final firstName = appState.auth.name.trim().split(' ').first;
    final activeMode = _effectiveMode(appState.preferences.scenario);

    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          // Latar gradien emas-pastel hangat di atas seperti 201637.png
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    BussnColors.primarySoft,
                    Color(0xFFFFF3D1),
                    BussnColors.bg,
                    BussnColors.bgWarm,
                  ],
                  stops: [0.0, 0.28, 0.52, 1.0],
                ),
              ),
            ),
          ),
          CustomScrollView(
            slivers: [
                // Header krem #F1E7D1 berlekuk di kanan untuk avatar (persis 201637.png)
                SliverToBoxAdapter(
                  child: _HomeNotchedHeader(
                    userName: firstName.isEmpty
                        ? BussnDummy.sampleUserName
                        : firstName,
                    businessName: appState.profile.businessName,
                    onTapAvatar: () => context.go('/profil'),
                  ),
                ),

                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    BussnSpacing.page,
                    BussnSpacing.sm,
                    BussnSpacing.page,
                    118,
                  ),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      // Pengalih 3 keadaan Beranda (Isi / Hari ke-1 / Memuat) + akses /galeri
                      SizedBox(
                        width: double.infinity,
                        child: Wrap(
                          spacing: BussnSpacing.sm,
                          runSpacing: BussnSpacing.xs,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Wrap(
                              spacing: BussnSpacing.xs + 2,
                              runSpacing: BussnSpacing.xs,
                              children: [
                                BussnChip(
                                  label: 'Isi',
                                  selected: activeMode == HomeViewMode.isi,
                                  onTap: () => _switchMode(HomeViewMode.isi),
                                ),
                                BussnChip(
                                  label: 'Hari ke-1',
                                  selected:
                                      activeMode == HomeViewMode.hariPertama,
                                  onTap: () =>
                                      _switchMode(HomeViewMode.hariPertama),
                                ),
                                BussnChip(
                                  label: 'Memuat',
                                  selected: activeMode == HomeViewMode.memuat,
                                  onTap: () => _switchMode(HomeViewMode.memuat),
                                ),
                              ],
                            ),
                            BussnChip(
                              label: 'Galeri',
                              icon: Icons.widgets_outlined,
                              onTap: () => context.push('/galeri'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: BussnSpacing.md),

                      // Isi sesuai keadaan aktif
                      if (activeMode == HomeViewMode.isi)
                        ..._buildFilledBody(appState)
                      else if (activeMode == HomeViewMode.hariPertama)
                        ..._buildDayOneBody(appState)
                      else
                        ..._buildLoadingBody(),
                    ]),
                  ),
                ),
              ],
            ),
        ],
      ),
      bottomNavigationBar: BussnBottomNav(
        selectedIndex: _selectedNavIdx,
        onSelectTab: (idx) {
          setState(() => _selectedNavIdx = idx);
          if (idx == 0) return;
          if (idx == 1) {
            context.go('/laporan');
            return;
          }
          if (idx == 3) {
            context.go('/diagnosis');
            return;
          }
          if (idx == 4) {
            context.go('/profil');
            return;
          }
          final name = BussnNavTab.values[idx].label;
          _showSnack('Menu $name akan diisi pada tahap berikutnya.');
        },
        onTapCatat: _openCatatSheet,
      ),
    );
  }

  /// Beranda Keadaan Isi: meteran skor (count-up saat dibuka), disclaimer, omzet, streak, pintasan, 3 masalah teratas.
  List<Widget> _buildFilledBody(BussnAppState appState) {
    final diag = appState.diagnosis;
    final todayTxCount = appState.transactions
        .where((t) => t.isIncome && t.isToday && t.tag != 'pribadi')
        .length;

    return [
      // Kartu Skor Utama di area atas/header (menghitung naik saat Beranda dibuka)
      BussnStaggeredEnter(
        index: 0,
        replayKey: _scoreReplayKey,
        child: Container(
          width: double.infinity,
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
              LayoutBuilder(
                builder: (context, constraints) {
                  final textScale = MediaQuery.textScalerOf(context).scale(1.0);
                  final stackVertical =
                      constraints.maxWidth < 275 || textScale > 1.22;

                  final gauge = ScoreGauge(
                    score: diag.score,
                    size: stackVertical ? 142 : 122,
                    strokeWidth: stackVertical ? 12 : 11,
                    replayKey: _scoreReplayKey,
                  );

                  final details = Column(
                    crossAxisAlignment: stackVertical
                        ? CrossAxisAlignment.center
                        : CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Skor Kesiapan Usaha',
                        style: BussnTypography.title16,
                        textAlign:
                            stackVertical ? TextAlign.center : TextAlign.start,
                      ),
                      const SizedBox(height: BussnSpacing.xs),
                      Text(
                        diag.scoreSummary,
                        style: BussnTypography.body14.copyWith(
                          color: BussnColors.textMuted,
                        ),
                        textAlign:
                            stackVertical ? TextAlign.center : TextAlign.start,
                      ),
                    ],
                  );

                  if (stackVertical) {
                    return Column(
                      children: [
                        gauge,
                        const SizedBox(height: BussnSpacing.md),
                        details,
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      gauge,
                      const SizedBox(width: BussnSpacing.lg),
                      Expanded(child: details),
                    ],
                  );
                },
              ),
              const SizedBox(height: BussnSpacing.md),
              ConfidenceBadge(sample: diag.confidence),
              const SizedBox(height: BussnSpacing.md),
              BussnButton(
                label: 'Cek Detail Kesiapan',
                trailingIcon: Icons.arrow_forward_rounded,
                onPressed: () => context.go('/diagnosis'),
              ),
            ],
          ),
        ),
      ),

      const SizedBox(height: BussnSpacing.md),

      // Disclaimer wajib pada layar skor
      const DisclaimerBanner(),

      const SizedBox(height: BussnSpacing.lg),

      // Omzet Hari Ini (live dari transaksi) + Streak Catat
      BussnStaggeredEnter(
        index: 1,
        replayKey: _scoreReplayKey,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final textScale = MediaQuery.textScalerOf(context).scale(1.0);
            final stackMetrics = constraints.maxWidth < 305 || textScale > 1.22;

            final omzetCard = _HomeMetricCard(
              icon: Icons.payments_outlined,
              label: 'Omzet hari ini',
              value: formatRupiah(appState.todaySalesTotal),
              caption: '$todayTxCount catatan masuk hari ini',
              captionPositive: true,
            );

            final streakCard = _HomeMetricCard(
              icon: Icons.local_fire_department_outlined,
              label: 'Streak catat',
              value: diag.streakLabel,
              caption: diag.streakNote,
              captionPositive: false,
            );

            if (stackMetrics) {
              return Column(
                children: [
                  omzetCard,
                  const SizedBox(height: BussnSpacing.md),
                  streakCard,
                ],
              );
            }
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: omzetCard),
                  const SizedBox(width: BussnSpacing.md),
                  Expanded(child: streakCard),
                ],
              ),
            );
          },
        ),
      ),

      const SizedBox(height: BussnSpacing.xl),

      // Pintasan Cepat bergaya 4 kotak kuning pastel #FFE093 dari 201637.png
      BussnStaggeredEnter(
        index: 2,
        replayKey: _scoreReplayKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Pintasan cepat', style: BussnTypography.title16),
            const SizedBox(height: BussnSpacing.xs),
            Text(
              'Aksi harian paling sering kamu pakai',
              style: BussnTypography.caption12.copyWith(fontSize: 13),
            ),
            const SizedBox(height: BussnSpacing.md),
            _QuickShortcutsGrid(
              onTapScan: () => context.push('/catat/scan'),
              onTapQuickSale: () => context.push('/catat/penjualan'),
              onTapTransactions: () => context.push('/transaksi'),
              onTapCatalog: () => context.push('/katalog'),
            ),
          ],
        ),
      ),

      const SizedBox(height: BussnSpacing.xl),

      // 3 Masalah Teratas memakai ProblemCard Task 1
      Text('3 Masalah teratas', style: BussnTypography.title16),
      const SizedBox(height: BussnSpacing.xs),
      Text(
        'Fokus perbaikan yang paling berdampak ke kesehatan usahamu',
        style: BussnTypography.caption12.copyWith(fontSize: 13),
      ),
      const SizedBox(height: BussnSpacing.md),
      for (int i = 0; i < diag.problems.length; i++) ...[
        BussnStaggeredEnter(
          index: 3 + i,
          replayKey: _scoreReplayKey,
          child: ProblemCard(
            problem: diag.problems[i],
            onConvertToAction: () async {
              final prob = diag.problems[i];
              await ref
                  .read(bussnAppProvider.notifier)
                  .addActionFromProblem(prob);
              if (!mounted) return;
              _showSnack('"${prob.title}" ditambahkan ke Action Plan.');
              context.push('/action-plan');
            },
          ),
        ),
        if (i < diag.problems.length - 1)
          const SizedBox(height: BussnSpacing.md),
      ],
    ];
  }

  /// Beranda Versi Hari Pertama (Kosong) mengacu pada 201637.png & PRD 6.5.
  List<Widget> _buildDayOneBody(BussnAppState appState) {
    final completedSteps = appState.preferences.completedDayOneSteps;
    return [
      // Kartu Hero persis gaya 201637.png + Diagnosis Awal sementara
      BussnStaggeredEnter(
        index: 0,
        replayKey: _scoreReplayKey,
        child: Container(
          width: double.infinity,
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
              Text(
                'Seberapa siap bisnismu untuk berkembang?',
                style: BussnTypography.h3_20,
              ),
              const SizedBox(height: BussnSpacing.xs),
              Text(
                'Evaluasi kondisi bisnis secara sederhana dan transparan sebelum mencari modal.',
                style: BussnTypography.body14.copyWith(
                  color: BussnColors.textMuted,
                ),
              ),
              const SizedBox(height: BussnSpacing.md),
              LayoutBuilder(
                builder: (context, constraints) {
                  final textScale = MediaQuery.textScalerOf(context).scale(1.0);
                  final stackVertical =
                      constraints.maxWidth < 275 || textScale > 1.22;

                  final gauge = ScoreGauge(
                    score: BussnDummy.homeDayOneScore,
                    size: stackVertical ? 136 : 114,
                    strokeWidth: 10,
                    replayKey: _scoreReplayKey,
                  );

                  final info = Column(
                    crossAxisAlignment: stackVertical
                        ? CrossAxisAlignment.center
                        : CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Skor Awal ${BussnDummy.homeDayOneScore} / 100',
                        style: BussnTypography.tabular(BussnTypography.title16),
                        textAlign:
                            stackVertical ? TextAlign.center : TextAlign.start,
                      ),
                      const SizedBox(height: BussnSpacing.xs),
                      Text(
                        BussnDummy.homeDayOneSummary,
                        style: BussnTypography.body14.copyWith(
                          color: BussnColors.textMuted,
                        ),
                        textAlign:
                            stackVertical ? TextAlign.center : TextAlign.start,
                      ),
                    ],
                  );

                  if (stackVertical) {
                    return Column(
                      children: [
                        gauge,
                        const SizedBox(height: BussnSpacing.md),
                        info,
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      gauge,
                      const SizedBox(width: BussnSpacing.md),
                      Expanded(child: info),
                    ],
                  );
                },
              ),
              const SizedBox(height: BussnSpacing.md),
              const ConfidenceBadge(sample: BussnDummy.homeDayOneConfidence),
              const SizedBox(height: BussnSpacing.md),
              BussnButton(
                label: 'Catat penjualan pertama',
                trailingIcon: Icons.arrow_forward_rounded,
                onPressed: _openCatatSheet,
              ),
            ],
          ),
        ),
      ),

      const SizedBox(height: BussnSpacing.md),
      const DisclaimerBanner(),
      const SizedBox(height: BussnSpacing.lg),

      // Daftar periksa 3 langkah hari pertama (PRD 6.5)
      BussnStaggeredEnter(
        index: 1,
        replayKey: _scoreReplayKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Mulai dari 3 langkah ini', style: BussnTypography.title16),
            const SizedBox(height: BussnSpacing.xs),
            Text(
              'Ketuk langkah di bawah begitu kamu menyelesaikannya.',
              style: BussnTypography.caption12.copyWith(fontSize: 13),
            ),
            const SizedBox(height: BussnSpacing.md),
            for (int i = 0; i < BussnDummy.dayOneChecklist.length; i++) ...[
              _DayOneChecklistTile(
                item: BussnDummy.dayOneChecklist[i],
                done: completedSteps.contains(i),
                onTap: () =>
                    ref.read(bussnAppProvider.notifier).toggleDayOneStep(i),
              ),
              const SizedBox(height: BussnSpacing.sm),
            ],
          ],
        ),
      ),

      const SizedBox(height: BussnSpacing.lg),

      // EmptyState dari Task 1 untuk catatan hari pertama
      BussnStaggeredEnter(
        index: 2,
        replayKey: _scoreReplayKey,
        child: EmptyState(
          title: 'Belum ada transaksi tercatat',
          message:
              'Begitu kamu mencatat penjualan atau foto struk pertama, ringkasan omzet dan masalah usahamu langsung muncul di sini.',
          actionLabel: 'Buka menu Catat',
          onAction: _openCatatSheet,
        ),
      ),

      const SizedBox(height: BussnSpacing.xl),

      // Seksi "Yang akan kamu cek" (grid 4 aspek persis 201637.png)
      BussnStaggeredEnter(
        index: 3,
        replayKey: _scoreReplayKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Yang akan kamu cek', style: BussnTypography.title16),
            const SizedBox(height: BussnSpacing.xs),
            Text(
              'Kami akan menilai 4 aspek penting bisnismu',
              style: BussnTypography.caption12.copyWith(fontSize: 13),
            ),
            const SizedBox(height: BussnSpacing.md),
            Container(
              padding: const EdgeInsets.all(BussnSpacing.lg),
              decoration: BoxDecoration(
                color: BussnColors.surfaceCard,
                borderRadius: BussnRadius.cardAll,
                border: Border.all(color: BussnColors.border),
                boxShadow: BussnShadows.card,
              ),
              child: _FourAspectsGrid(items: BussnDummy.homeAspects),
            ),
          ],
        ),
      ),
    ];
  }

  /// Beranda Versi Memuat (Skeleton) memakai BussnSkeleton Task 1.
  List<Widget> _buildLoadingBody() {
    return [
      const BussnSkeletonCard(),
      const SizedBox(height: BussnSpacing.md),
      Row(
        children: const [
          Expanded(child: BussnSkeletonBox(height: 92, radius: BussnRadius.tile)),
          SizedBox(width: BussnSpacing.md),
          Expanded(child: BussnSkeletonBox(height: 92, radius: BussnRadius.tile)),
        ],
      ),
      const SizedBox(height: BussnSpacing.lg),
      const BussnSkeletonBox(height: 18, width: 150, radius: 8),
      const SizedBox(height: BussnSpacing.md),
      Container(
        padding: const EdgeInsets.all(BussnSpacing.lg),
        decoration: BoxDecoration(
          color: BussnColors.surfaceCard,
          borderRadius: BussnRadius.cardAll,
          border: Border.all(color: BussnColors.border),
        ),
        child: Column(
          children: const [
            Row(
              children: [
                Expanded(
                  child: BussnSkeletonBox(height: 76, radius: BussnRadius.tile),
                ),
                SizedBox(width: BussnSpacing.md),
                Expanded(
                  child: BussnSkeletonBox(height: 76, radius: BussnRadius.tile),
                ),
              ],
            ),
            SizedBox(height: BussnSpacing.md),
            Row(
              children: [
                Expanded(
                  child: BussnSkeletonBox(height: 76, radius: BussnRadius.tile),
                ),
                SizedBox(width: BussnSpacing.md),
                Expanded(
                  child: BussnSkeletonBox(height: 76, radius: BussnRadius.tile),
                ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: BussnSpacing.lg),
      const BussnSkeletonCard(),
    ];
  }
}

/// Header Beranda krem hangat (#F1E7D1) dengan lekukan organik di kanan untuk avatar
/// mengikuti Screenshot 2026-12-23 201637.png.
class _HomeNotchedHeader extends StatelessWidget {
  const _HomeNotchedHeader({
    required this.userName,
    required this.businessName,
    required this.onTapAvatar,
  });

  final String userName;
  final String businessName;
  final VoidCallback onTapAvatar;

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;

    return CustomPaint(
      painter: const _HomeHeaderNotchPainter(),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          BussnSpacing.page,
          topPad + BussnSpacing.md,
          BussnSpacing.page,
          BussnSpacing.xl,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const BussnLogo(iconSize: 24),
                  const SizedBox(height: BussnSpacing.sm),
                  Text(
                    'Halo $userName!',
                    style: BussnTypography.h2_24.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    businessName,
                    style: BussnTypography.caption12.copyWith(
                      color: BussnColors.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: BussnSpacing.md),
            BussnPressable(
              onTap: onTapAvatar,
              semanticLabel: 'Profil $userName',
              child: Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: const Color(0xFF233054),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: BussnColors.surface, width: 2.5),
                  boxShadow: BussnShadows.button,
                ),
                child: const Icon(
                  Icons.person_rounded,
                  size: 32,
                  color: BussnColors.primarySoft,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeHeaderNotchPainter extends CustomPainter {
  const _HomeHeaderNotchPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final baseBottom = size.height - 16;
    final notchCenter = size.width - 49;

    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, baseBottom)
      ..cubicTo(
        size.width - 8,
        baseBottom,
        notchCenter + 34,
        size.height,
        notchCenter,
        size.height,
      )
      ..cubicTo(
        notchCenter - 36,
        size.height,
        notchCenter - 46,
        baseBottom,
        notchCenter - 68,
        baseBottom,
      )
      ..lineTo(0, baseBottom)
      ..close();

    canvas.drawShadow(path, const Color(0x181F2430), 8, false);
    canvas.drawPath(path, Paint()..color = BussnColors.surfaceNav);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _HomeMetricCard extends StatelessWidget {
  const _HomeMetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.caption,
    required this.captionPositive,
  });

  final IconData icon;
  final String label;
  final String value;
  final String caption;
  final bool captionPositive;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(BussnSpacing.lg),
      decoration: BoxDecoration(
        color: BussnColors.surfaceCard,
        borderRadius: BussnRadius.tileAll,
        border: Border.all(color: BussnColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: BussnColors.primarySoft,
                  borderRadius: BussnRadius.chipAll,
                ),
                child: Icon(icon, size: 19, color: BussnColors.textPrimary),
              ),
              const SizedBox(width: BussnSpacing.sm),
              Expanded(
                child: Text(
                  label,
                  style: BussnTypography.caption12.copyWith(
                    color: BussnColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: BussnSpacing.md),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: BussnTypography.tabular(BussnTypography.h3_20),
            ),
          ),
          const SizedBox(height: BussnSpacing.xs),
          Text(
            caption,
            style: BussnTypography.caption12.copyWith(
              color: captionPositive
                  ? BussnColors.scoreGreenText
                  : BussnColors.yellowFieldText,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickShortcutsGrid extends StatelessWidget {
  const _QuickShortcutsGrid({
    required this.onTapScan,
    required this.onTapQuickSale,
    required this.onTapTransactions,
    required this.onTapCatalog,
  });

  final VoidCallback onTapScan;
  final VoidCallback onTapQuickSale;
  final VoidCallback onTapTransactions;
  final VoidCallback onTapCatalog;

  @override
  Widget build(BuildContext context) {
    final shortcuts = [
      ('Foto Struk', Icons.document_scanner_rounded, onTapScan),
      ('Catat Cepat', Icons.point_of_sale_rounded, onTapQuickSale),
      ('Transaksi', Icons.receipt_long_rounded, onTapTransactions),
      ('Katalog & Stok', Icons.inventory_2_outlined, onTapCatalog),
    ];

    return Container(
      padding: const EdgeInsets.all(BussnSpacing.lg),
      decoration: BoxDecoration(
        color: BussnColors.surfaceCard,
        borderRadius: BussnRadius.cardAll,
        border: Border.all(color: BussnColors.border),
        boxShadow: BussnShadows.card,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _PastelTileButton(
                  label: shortcuts[0].$1,
                  icon: shortcuts[0].$2,
                  onTap: shortcuts[0].$3,
                ),
              ),
              const SizedBox(width: BussnSpacing.md),
              Expanded(
                child: _PastelTileButton(
                  label: shortcuts[1].$1,
                  icon: shortcuts[1].$2,
                  onTap: shortcuts[1].$3,
                ),
              ),
            ],
          ),
          const SizedBox(height: BussnSpacing.md),
          Row(
            children: [
              Expanded(
                child: _PastelTileButton(
                  label: shortcuts[2].$1,
                  icon: shortcuts[2].$2,
                  onTap: shortcuts[2].$3,
                ),
              ),
              const SizedBox(width: BussnSpacing.md),
              Expanded(
                child: _PastelTileButton(
                  label: shortcuts[3].$1,
                  icon: shortcuts[3].$2,
                  onTap: shortcuts[3].$3,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PastelTileButton extends StatelessWidget {
  const _PastelTileButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return BussnPressable(
      onTap: onTap,
      semanticLabel: 'Pintasan $label',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 68,
            width: double.infinity,
            decoration: BoxDecoration(
              color: BussnColors.primarySoft,
              borderRadius: BussnRadius.tileAll,
              boxShadow: BussnShadows.tile,
            ),
            child: Center(
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: BussnColors.surface.withValues(alpha: 0.85),
                  borderRadius: BussnRadius.chipAll,
                ),
                child: Icon(icon, size: 24, color: BussnColors.textPrimary),
              ),
            ),
          ),
          const SizedBox(height: BussnSpacing.sm),
          Text(
            label,
            textAlign: TextAlign.center,
            style: BussnTypography.caption12.copyWith(
              color: BussnColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _FourAspectsGrid extends StatelessWidget {
  const _FourAspectsGrid({required this.items});

  final List<HomeAspectItem> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (int row = 0; row < 2; row++) ...[
          if (row > 0) const SizedBox(height: BussnSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (int col = 0; col < 2; col++) ...[
                if (col > 0) const SizedBox(width: BussnSpacing.md),
                Expanded(
                  child: Column(
                    children: [
                      Container(
                        height: 68,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: BussnColors.primarySoft,
                          borderRadius: BussnRadius.tileAll,
                          boxShadow: BussnShadows.tile,
                        ),
                        child: Center(
                          child: Icon(
                            items[row * 2 + col].icon,
                            size: 30,
                            color: BussnColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(height: BussnSpacing.sm),
                      Text(
                        items[row * 2 + col].title,
                        textAlign: TextAlign.center,
                        style: BussnTypography.caption12.copyWith(
                          color: BussnColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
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

class _DayOneChecklistTile extends StatelessWidget {
  const _DayOneChecklistTile({
    required this.item,
    required this.done,
    required this.onTap,
  });

  final DayOneChecklistItem item;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return BussnPressable(
      onTap: onTap,
      semanticLabel: '${item.title}, ${done ? "selesai" : "belum selesai"}',
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.all(BussnSpacing.md),
        decoration: BoxDecoration(
          color: done ? BussnColors.scoreGreenBg : BussnColors.surfaceCard,
          borderRadius: BussnRadius.tileAll,
          border: Border.all(
            color: done ? BussnColors.scoreGreen : BussnColors.border,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: done ? BussnColors.scoreGreen : BussnColors.primarySoft,
                borderRadius: BussnRadius.chipAll,
              ),
              child: Icon(
                done ? Icons.check_rounded : item.icon,
                size: 20,
                color: done ? BussnColors.textOnDark : BussnColors.textPrimary,
              ),
            ),
            const SizedBox(width: BussnSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: BussnTypography.body14Medium.copyWith(
                      decoration: done ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  Text(item.subtitle, style: BussnTypography.caption12),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

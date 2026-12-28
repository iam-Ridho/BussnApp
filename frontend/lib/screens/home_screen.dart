import 'dart:ui' show lerpDouble;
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
import '../widgets/bussn_bottom_nav.dart';
import '../widgets/bussn_button.dart';
import '../widgets/bussn_illustration.dart';
import '../widgets/bussn_skeleton.dart';
import '../widgets/confidence_badge.dart';
import '../widgets/demo_mode_bar.dart';
import '../widgets/disclaimer_banner.dart';
import '../widgets/empty_state.dart';
import '../widgets/hairline_group.dart';
import '../widgets/problem_card.dart';
import '../widgets/score_gauge.dart';

enum HomeViewMode { isi, hariPertama, memuat }

/// Layar Beranda BussnApp mengacu pada Screenshot 2026-12-23 201637.png & 201423.png.
/// Tetap memakai CustomScrollView (kompatibel test Task 5) dengan header bertakik menyusut,
/// strip metrik 3 kolom, 4 pintasan keycap 3D, grid 4 aspek flat, & CTA Action Plan.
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
    final displayUserName =
        firstName.isEmpty ? BussnDummy.sampleUserName : firstName;
    final activeMode = _effectiveMode(appState.preferences.scenario);
    final topPad = MediaQuery.paddingOf(context).top;

    final modeIndex = switch (activeMode) {
      HomeViewMode.isi => 0,
      HomeViewMode.hariPertama => 1,
      HomeViewMode.memuat => 2,
    };

    return Scaffold(
      extendBody: true,
      body: BussnWarmCanvas(
        rays: BussnRays.topRight,
        child: CustomScrollView(
          slivers: [
            // Header krem #F1E7D1 berlekuk di kanan yang menyusut halus saat digulir
            SliverPersistentHeader(
              pinned: true,
              delegate: _CollapsingNotchedHeaderDelegate(
                topPadding: topPad,
                textScale: MediaQuery.textScalerOf(context).scale(1.0),
                userName: displayUserName,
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
                  if (useDemoMode) ...[
                    // Kontrol mode demo ramping satu baris + tombol teks kecil Galeri
                    DemoModeBar(
                      options: const ['Isi', 'Hari ke-1', 'Memuat'],
                      selectedIndex: modeIndex,
                      onSelect: (idx) {
                        final modes = [
                          HomeViewMode.isi,
                          HomeViewMode.hariPertama,
                          HomeViewMode.memuat,
                        ];
                        _switchMode(modes[idx]);
                      },
                      trailing: BussnPressable(
                        onTap: () => context.push('/galeri'),
                        semanticLabel: 'Buka Galeri Komponen',
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minHeight: BussnSpacing.touchMin - 4,
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: BussnSpacing.sm + 2,
                              vertical: BussnSpacing.xs + 2,
                            ),
                            decoration: BoxDecoration(
                              color: BussnColors.surface,
                              borderRadius: BussnRadius.pillAll,
                              border: Border.all(color: BussnColors.border),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.widgets_outlined,
                                  size: 15,
                                  color: BussnColors.textPrimary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Galeri',
                                  style: BussnTypography.caption12.copyWith(
                                    color: BussnColors.textPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: BussnSpacing.md),
                  ],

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
          _showSnack('Menu $name dipilih.');
        },
        onTapCatat: _openCatatSheet,
      ),
    );
  }

  /// Beranda Keadaan Isi: hero skor krem lebar, strip metrik 3 kolom, pintasan 3D,
  /// grid 4 aspek, CTA Action Plan, dan 3 masalah teratas (hanya #1 amber).
  List<Widget> _buildFilledBody(BussnAppState appState) {
    final diag = appState.diagnosis;
    final todayTxCount = appState.transactions
        .where((t) => t.isToday && t.tag != 'pribadi')
        .length;

    return [
      if (appState.pendingSyncCount > 0) ...[
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: BussnSpacing.md,
            vertical: BussnSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: appState.syncNearLimit
                ? BussnColors.scoreRedBg
                : BussnColors.scoreOrangeBg,
            borderRadius: BussnRadius.inputAll,
            border: Border.all(
              color: appState.syncNearLimit
                  ? BussnColors.scoreRed
                  : BussnColors.scoreOrange,
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.cloud_upload_outlined,
                size: 18,
                color: appState.syncNearLimit
                    ? BussnColors.scoreRedText
                    : BussnColors.scoreOrangeText,
              ),
              const SizedBox(width: BussnSpacing.sm),
              Expanded(
                child: Text(
                  appState.syncNearLimit
                      ? 'Antrean offline hampir penuh (${appState.pendingSyncCount}/500). Segera sinkronkan.'
                      : '${appState.pendingSyncCount} catatan menunggu sinkron ke server.',
                  style: BussnTypography.caption12.copyWith(
                    color: BussnColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              BussnPressable(
                onTap: () =>
                    ref.read(bussnAppProvider.notifier).flushOfflineQueue(),
                semanticLabel: 'Sinkronkan antrean offline',
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: BussnSpacing.sm,
                    vertical: 4,
                  ),
                  child: Text(
                    'Sinkronkan',
                    style: BussnTypography.caption12.copyWith(
                      color: BussnColors.textAccentLink,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: BussnSpacing.md),
      ],
      // Kartu Skor Utama bergaya 201423.png (krem lebar berbayangan soft, tanpa border kaku)
      BussnStaggeredEnter(
        index: 0,
        replayKey: _scoreReplayKey,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(BussnSpacing.lg + 2),
          decoration: BoxDecoration(
            color: BussnColors.surfaceCard,
            borderRadius: BussnRadius.cardAll,
            boxShadow: BussnShadows.soft,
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
                    size: stackVertical ? 142 : 124,
                    strokeWidth: stackVertical ? 14 : 13,
                    replayKey: _scoreReplayKey,
                  );

                  final details = Column(
                    crossAxisAlignment: stackVertical
                        ? CrossAxisAlignment.center
                        : CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Skor Kesiapan Usaha',
                        style: BussnTypography.title16.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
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

      // Strip metrik editorial 3 kolom (satu permukaan bersih bersekat vertikal)
      BussnStaggeredEnter(
        index: 1,
        replayKey: _scoreReplayKey,
        child: _HomeEditorialMetricStrip(
          omzet: formatRupiah(appState.todaySalesTotal),
          txCount: '$todayTxCount catatan',
          streak: diag.streakLabel,
        ),
      ),

      const SizedBox(height: BussnSpacing.md),

      // Pintasan Cepat 4 tile pastel keycap 3D (muat di atas lipatan)
      BussnStaggeredEnter(
        index: 2,
        replayKey: _scoreReplayKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Pintasan cepat', style: BussnTypography.title16),
            const SizedBox(height: 2),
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

      // Grid 4 Aspek Kesiapan (mengacu 201637.png dengan 4 ilustrasi flat bertinta)
      BussnStaggeredEnter(
        index: 3,
        replayKey: _scoreReplayKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Yang akan kamu cek', style: BussnTypography.title16),
            const SizedBox(height: 2),
            Text(
              'Kami menilai 4 aspek penting bisnismu',
              style: BussnTypography.caption12.copyWith(fontSize: 13),
            ),
            const SizedBox(height: BussnSpacing.md),
            Container(
              padding: const EdgeInsets.all(BussnSpacing.lg),
              decoration: BoxDecoration(
                color: BussnColors.bgWarm,
                borderRadius: BussnRadius.cardAll,
                border: Border.all(color: BussnColors.border),
              ),
              child: _FourAspectsGrid(items: BussnDummy.homeAspects),
            ),
          ],
        ),
      ),

      const SizedBox(height: BussnSpacing.md),

      // CTA Action Plan bergaya kartu bawah 201423.png (pastel + clipboardCheck + chevron)
      BussnStaggeredEnter(
        index: 4,
        replayKey: _scoreReplayKey,
        child: _ActionPlanCtaCard(
          onTap: () => context.push('/action-plan'),
        ),
      ),

      const SizedBox(height: BussnSpacing.md),
      const DisclaimerBanner(),
      const SizedBox(height: BussnSpacing.xl),

      // 3 Masalah Teratas: hanya masalah #1 pakai OrganicAmberCard, sisanya krem keycap
      Text('3 Masalah teratas', style: BussnTypography.title16),
      const SizedBox(height: 2),
      Text(
        'Fokus perbaikan yang paling berdampak ke kesehatan usahamu',
        style: BussnTypography.caption12.copyWith(fontSize: 13),
      ),
      const SizedBox(height: BussnSpacing.md),
      if (diag.problems.isEmpty)
        Container(
          padding: const EdgeInsets.all(BussnSpacing.lg),
          decoration: BoxDecoration(
            color: BussnColors.surface,
            borderRadius: BussnRadius.cardAll,
            border: Border.all(color: BussnColors.border),
          ),
          child: Text(
            'Belum ada masalah prioritas terdeteksi dari data usahamu saat ini.',
            style: BussnTypography.body14.copyWith(
              color: BussnColors.textMuted,
            ),
          ),
        )
      else
        for (int i = 0; i < diag.problems.length; i++) ...[
        BussnStaggeredEnter(
          index: 5,
          replayKey: _scoreReplayKey,
          child: ProblemCard(
            problem: diag.problems[i],
            emphasis: i == 0,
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

  /// Beranda Versi Hari Pertama (Kosong) mengacu 201637.png & PRD 6.5.
  List<Widget> _buildDayOneBody(BussnAppState appState) {
    final completedSteps = appState.preferences.completedDayOneSteps;
    final totalSteps = BussnDummy.dayOneChecklist.length;
    final doneCount = completedSteps.length.clamp(0, totalSteps);

    return [
      // Kartu Hero Hari Pertama dengan ilustrasi 3D notepad_pen + skor awal
      BussnStaggeredEnter(
        index: 0,
        replayKey: _scoreReplayKey,
        child: Container(
          width: double.infinity,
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
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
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
                      ],
                    ),
                  ),
                  const SizedBox(width: BussnSpacing.sm),
                  const BussnIllustration(
                    art: BussnArt.notepadPen,
                    size: 72,
                    contactShadow: true,
                  ),
                ],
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
                    strokeWidth: 11,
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

      // Daftar periksa 3 langkah dalam HairlineGroup (nomor di lingkaran emas + progres bar)
      BussnStaggeredEnter(
        index: 1,
        replayKey: _scoreReplayKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Mulai dari 3 langkah ini',
                    style: BussnTypography.title16,
                  ),
                ),
                Text(
                  '$doneCount/$totalSteps selesai',
                  style: BussnTypography.tabular(
                    BussnTypography.caption12.copyWith(
                      color: BussnColors.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: BussnSpacing.sm),
            ClipRRect(
              borderRadius: BussnRadius.pillAll,
              child: Container(
                height: 7,
                width: double.infinity,
                color: BussnColors.surfaceNav,
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: totalSteps == 0 ? 0 : doneCount / totalSteps,
                  child: Container(
                    decoration: BoxDecoration(
                      color: BussnColors.primary,
                      borderRadius: BussnRadius.pillAll,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: BussnSpacing.md),
            HairlineGroup(
              children: [
                for (int i = 0; i < totalSteps; i++)
                  _DayOneChecklistRow(
                    stepNumber: i + 1,
                    item: BussnDummy.dayOneChecklist[i],
                    done: completedSteps.contains(i),
                    onTap: () => ref
                        .read(bussnAppProvider.notifier)
                        .toggleDayOneStep(i),
                  ),
              ],
            ),
          ],
        ),
      ),

      const SizedBox(height: BussnSpacing.lg),

      BussnStaggeredEnter(
        index: 2,
        replayKey: _scoreReplayKey,
        child: EmptyState(
          art: BussnArt.notepadPen,
          title: 'Belum ada transaksi tercatat',
          message:
              'Begitu kamu mencatat penjualan atau foto struk pertama, ringkasan omzet dan masalah usahamu langsung muncul di sini.',
          actionLabel: 'Buka menu Catat',
          onAction: _openCatatSheet,
        ),
      ),

      const SizedBox(height: BussnSpacing.xl),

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
                color: BussnColors.bgWarm,
                borderRadius: BussnRadius.cardAll,
                border: Border.all(color: BussnColors.border),
              ),
              child: _FourAspectsGrid(items: BussnDummy.homeAspects),
            ),
          ],
        ),
      ),
    ];
  }

  /// Beranda Versi Memuat (Skeleton mengikuti bentuk hero + strip metrik + grid 2×2).
  List<Widget> _buildLoadingBody() {
    return [
      const BussnSkeletonCard(),
      const SizedBox(height: BussnSpacing.md),
      Container(
        padding: const EdgeInsets.all(BussnSpacing.lg),
        decoration: BoxDecoration(
          color: BussnColors.surface,
          borderRadius: BussnRadius.cardAll,
          boxShadow: BussnShadows.soft,
        ),
        child: const Row(
          children: [
            Expanded(child: BussnSkeletonBox(height: 46, radius: 10)),
            SizedBox(width: BussnSpacing.md),
            Expanded(child: BussnSkeletonBox(height: 46, radius: 10)),
            SizedBox(width: BussnSpacing.md),
            Expanded(child: BussnSkeletonBox(height: 46, radius: 10)),
          ],
        ),
      ),
      const SizedBox(height: BussnSpacing.lg),
      const BussnSkeletonBox(height: 18, width: 150, radius: 8),
      const SizedBox(height: BussnSpacing.md),
      Container(
        padding: const EdgeInsets.all(BussnSpacing.lg),
        decoration: BoxDecoration(
          color: BussnColors.surfaceCard,
          borderRadius: BussnRadius.cardAll,
          boxShadow: BussnShadows.soft,
        ),
        child: const Column(
          children: [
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

/// Header Beranda bertakik ala 201637.png yang menyusut mulus saat digulir.
/// Hanya merender SATU Text('Halo $userName!') agar `find.text('Halo Said!')` selalu findsOneWidget.
class _CollapsingNotchedHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _CollapsingNotchedHeaderDelegate({
    required this.topPadding,
    required this.textScale,
    required this.userName,
    required this.businessName,
    required this.onTapAvatar,
  });

  final double topPadding;
  final double textScale;
  final String userName;
  final String businessName;
  final VoidCallback onTapAvatar;

  double get _clampedScale => textScale.clamp(1.0, 1.45);

  @override
  double get maxExtent => topPadding + (104 * _clampedScale);

  @override
  double get minExtent => topPadding + (58 * _clampedScale);

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final range = (maxExtent - minExtent).clamp(1.0, double.infinity);
    final t = (shrinkOffset / range).clamp(0.0, 1.0);
    final avatarSize = lerpDouble(60, 38, t)!;
    final greetingSize = lerpDouble(24, 16, t)!;
    final showExpandedMeta = t < 0.55;

    return SizedBox.expand(
      child: CustomPaint(
        painter: _HomeHeaderNotchPainter(collapseT: t),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            BussnSpacing.page,
            topPadding + lerpDouble(10, 6, t)!,
            BussnSpacing.page,
            lerpDouble(18, 8, t)!,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: SizedBox(
                    width: 240,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            BussnLogo(
                              iconSize: lerpDouble(23, 19, t)!,
                              showWordmark: showExpandedMeta,
                            ),
                            if (!showExpandedMeta) ...[
                              const SizedBox(width: BussnSpacing.sm),
                              Flexible(
                                child: Text(
                                  'Halo $userName!',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: BussnTypography.title16.copyWith(
                                    fontSize: greetingSize,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        if (showExpandedMeta) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Halo $userName!',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: BussnTypography.h2_24.copyWith(
                              fontSize: greetingSize,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Opacity(
                            opacity: (1.0 - (t / 0.55)).clamp(0.0, 1.0),
                            child: Text(
                              businessName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: BussnTypography.caption12.copyWith(
                                color: BussnColors.textMuted,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: BussnSpacing.md),
              BussnPressable(
                onTap: onTapAvatar,
                semanticLabel: 'Profil $userName',
                child: Container(
                  width: avatarSize,
                  height: avatarSize,
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: BussnColors.glowWarm,
                    borderRadius:
                        BorderRadius.circular(lerpDouble(18, 12, t)!),
                    border: Border.all(
                      color: BussnColors.primary,
                      width: lerpDouble(3.0, 2.0, t)!,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: BussnColors.primary.withValues(alpha: 0.30),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius:
                        BorderRadius.circular(lerpDouble(14, 9, t)!),
                    child: ColoredBox(
                      color: const Color(0xFF263352),
                      child: BussnIllustration(
                        art: BussnArt.avatarSaid,
                        size: avatarSize - 4,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _CollapsingNotchedHeaderDelegate oldDelegate) {
    return oldDelegate.topPadding != topPadding ||
        oldDelegate.textScale != textScale ||
        oldDelegate.userName != userName ||
        oldDelegate.businessName != businessName;
  }
}

class _HomeHeaderNotchPainter extends CustomPainter {
  const _HomeHeaderNotchPainter({required this.collapseT});

  final double collapseT;

  @override
  void paint(Canvas canvas, Size size) {
    final notchDepth = lerpDouble(15.0, 0.0, collapseT)!;
    final baseBottom = size.height - notchDepth;
    final notchCenter = size.width - 50;

    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, baseBottom);

    if (notchDepth > 1.0) {
      path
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
        );
    }

    path
      ..lineTo(0, baseBottom)
      ..close();

    canvas.drawShadow(path, const Color(0x181F2430), 8, false);
    canvas.drawPath(path, Paint()..color = BussnColors.surfaceNav);
  }

  @override
  bool shouldRepaint(covariant _HomeHeaderNotchPainter oldDelegate) =>
      oldDelegate.collapseT != collapseT;
}

/// Strip metrik editorial 3 kolom (satu permukaan bersih bersekat garis vertikal).
class _HomeEditorialMetricStrip extends StatelessWidget {
  const _HomeEditorialMetricStrip({
    required this.omzet,
    required this.txCount,
    required this.streak,
  });

  final String omzet;
  final String txCount;
  final String streak;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(1.0);
        final stackVertical = constraints.maxWidth < 290 || textScale > 1.24;

        if (stackVertical) {
          return HairlineGroup(
            children: [
              _MetricRowFallback(label: 'Omzet hari ini', value: omzet),
              _MetricRowFallback(label: 'Transaksi masuk', value: txCount),
              _MetricRowFallback(label: 'Streak catat', value: streak),
            ],
          );
        }

        return Container(
          padding: const EdgeInsets.symmetric(
            horizontal: BussnSpacing.md,
            vertical: BussnSpacing.md + 2,
          ),
          decoration: BoxDecoration(
            color: BussnColors.surface,
            borderRadius: BussnRadius.cardAll,
            boxShadow: BussnShadows.soft,
          ),
          child: IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  flex: 5,
                  child: _MetricColumn(
                    label: 'Omzet hari ini',
                    value: omzet,
                    accentColor: BussnColors.scoreGreenText,
                  ),
                ),
                Container(width: 1, color: BussnColors.hairline),
                Expanded(
                  flex: 4,
                  child: _MetricColumn(
                    label: 'Transaksi',
                    value: txCount,
                  ),
                ),
                Container(width: 1, color: BussnColors.hairline),
                Expanded(
                  flex: 4,
                  child: _MetricColumn(
                    label: 'Streak catat',
                    value: streak,
                    accentColor: BussnColors.yellowFieldText,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MetricColumn extends StatelessWidget {
  const _MetricColumn({
    required this.label,
    required this.value,
    this.accentColor,
  });

  final String label;
  final String value;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: BussnSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: BussnTypography.caption12.copyWith(
              color: BussnColors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: BussnTypography.tabular(
                BussnTypography.title16.copyWith(
                  fontWeight: FontWeight.w800,
                  color: accentColor ?? BussnColors.textPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricRowFallback extends StatelessWidget {
  const _MetricRowFallback({required this.label, required this.value});

  final String label;
  final String value;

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
                color: BussnColors.textMuted,
              ),
            ),
          ),
          Text(
            value,
            style: BussnTypography.tabular(
              BussnTypography.body14Medium.copyWith(
                fontWeight: FontWeight.w800,
              ),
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
      ('Foto Struk', BussnArt.receipt, onTapScan),
      ('Catat Cepat', BussnArt.cashRegister, onTapQuickSale),
      ('Transaksi', BussnArt.ledgerBook, onTapTransactions),
      ('Katalog & Stok', BussnArt.boxes, onTapCatalog),
    ];

    return Container(
      padding: const EdgeInsets.all(BussnSpacing.lg),
      decoration: BoxDecoration(
        color: BussnColors.surfaceCard,
        borderRadius: BussnRadius.cardAll,
        boxShadow: BussnShadows.soft,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _PastelTileButton(
                  label: shortcuts[0].$1,
                  art: shortcuts[0].$2,
                  onTap: shortcuts[0].$3,
                ),
              ),
              const SizedBox(width: BussnSpacing.md),
              Expanded(
                child: _PastelTileButton(
                  label: shortcuts[1].$1,
                  art: shortcuts[1].$2,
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
                  art: shortcuts[2].$2,
                  onTap: shortcuts[2].$3,
                ),
              ),
              const SizedBox(width: BussnSpacing.md),
              Expanded(
                child: _PastelTileButton(
                  label: shortcuts[3].$1,
                  art: shortcuts[3].$2,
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
    required this.art,
    required this.onTap,
  });

  final String label;
  final BussnArt art;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return BussnPressable(
      onTap: onTap,
      semanticLabel: 'Pintasan $label',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Container(
              height: 68,
              width: double.infinity,
              decoration: BoxDecoration(
                color: BussnColors.primarySoft,
                borderRadius: BussnRadius.tileAll,
                boxShadow: BussnShadows.keycap(BussnColors.pastelLip),
              ),
              child: Center(
                child: BussnIllustration(art: art, size: 50),
              ),
            ),
          ),
          const SizedBox(height: BussnSpacing.xs + 2),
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

/// Grid 4 Aspek Kesiapan (persis 201637.png) memakai 4 ilustrasi flat bertinta Gaya B.
class _FourAspectsGrid extends StatelessWidget {
  const _FourAspectsGrid({required this.items});

  final List<HomeAspectItem> items;

  static const _aspectArts = [
    BussnArt.aspectKeuangan,
    BussnArt.aspectAdministrasi,
    BussnArt.aspectPemisahan,
    BussnArt.aspectPertumbuhan,
  ];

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
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Container(
                          height: 76,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: BussnColors.primarySoft,
                            borderRadius: BussnRadius.tileAll,
                            boxShadow:
                                BussnShadows.keycap(BussnColors.pastelLip),
                          ),
                          child: Center(
                            child: BussnIllustration(
                              art: _aspectArts[(row * 2 + col) % 4],
                              size: 62,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: BussnSpacing.xs + 2),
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

/// Kartu CTA Action Plan bergaya 201423.png (pastel emas keycap + art clipboardCheck + chevron).
class _ActionPlanCtaCard extends StatelessWidget {
  const _ActionPlanCtaCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return BussnPressable(
      onTap: onTap,
      semanticLabel: 'Lihat Action Plan',
      child: Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: BussnSpacing.lg,
            vertical: BussnSpacing.md + 2,
          ),
          decoration: BoxDecoration(
            color: BussnColors.primarySoft,
            borderRadius: BussnRadius.tileAll,
            boxShadow: BussnShadows.keycap(BussnColors.pastelLip),
          ),
          child: Row(
            children: [
              const BussnIllustration(
                art: BussnArt.clipboardCheck,
                size: 52,
              ),
              const SizedBox(width: BussnSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lihat Action Plan',
                      style: BussnTypography.title16.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Dapatkan langkah konkret sesuai kebutuhan bisnismu',
                      style: BussnTypography.caption12.copyWith(
                        color: BussnColors.textPrimary.withValues(alpha: 0.78),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: BussnColors.textPrimary,
                size: 24,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DayOneChecklistRow extends StatelessWidget {
  const _DayOneChecklistRow({
    required this.stepNumber,
    required this.item,
    required this.done,
    required this.onTap,
  });

  final int stepNumber;
  final DayOneChecklistItem item;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return BussnPressable(
      onTap: onTap,
      semanticLabel: '${item.title}, ${done ? "selesai" : "belum selesai"}',
      child: Container(
        constraints: const BoxConstraints(minHeight: 60),
        color: done ? BussnColors.scoreGreenBg.withValues(alpha: 0.55) : null,
        padding: const EdgeInsets.symmetric(
          horizontal: BussnSpacing.lg,
          vertical: BussnSpacing.md,
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: done ? BussnColors.scoreGreen : BussnColors.primary,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: done
                    ? const Icon(
                        Icons.check_rounded,
                        size: 19,
                        color: BussnColors.textOnDark,
                      )
                    : Text(
                        '$stepNumber',
                        style: BussnTypography.tabular(
                          BussnTypography.body14Medium.copyWith(
                            fontWeight: FontWeight.w800,
                            color: BussnColors.textPrimary,
                          ),
                        ),
                      ),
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
                      fontWeight: FontWeight.w700,
                      color: done
                          ? BussnColors.textMuted
                          : BussnColors.textPrimary,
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

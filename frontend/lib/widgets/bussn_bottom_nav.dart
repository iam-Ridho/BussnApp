import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../data/dummy.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';
import 'bussn_illustration.dart';
import 'bussn_sunburst.dart';

/// Item menu navigasi bawah 5 menu (PRD 6.2 & TASK_1.md).
enum BussnNavTab {
  beranda('Beranda', Icons.home_outlined, Icons.home_rounded),
  laporan('Laporan', Icons.bar_chart_rounded, Icons.bar_chart_rounded),
  catat('Catat', Icons.add_rounded, Icons.add_rounded),
  diagnosis(
    'Diagnosis',
    Icons.assignment_outlined,
    Icons.assignment_turned_in_rounded,
  ),
  profil('Profil', Icons.person_outline_rounded, Icons.person_rounded);

  const BussnNavTab(this.label, this.icon, this.activeIcon);

  final String label;
  final IconData icon;
  final IconData activeIcon;
}

/// Navigasi bawah 5 menu bergaya acuan (201637.png, 201423.png, 201715.png):
/// bilah krem #F1E7D1 bertonjolan tengah + bayangan atas lembut,
/// tab aktif memancarkan `SunburstGlow`, tombol Catat tengah berbentuk keycap emas bulat.
class BussnBottomNav extends StatelessWidget {
  const BussnBottomNav({
    super.key,
    required this.selectedIndex,
    required this.onSelectTab,
    required this.onTapCatat,
  });

  /// Indeks aktif 0..4 (2 = Catat).
  final int selectedIndex;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onTapCatat;

  @override
  Widget build(BuildContext context) {
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final duration = BussnMotion.duration(context, BussnMotion.navSlideDuration);
    final double clampedIndex = selectedIndex.clamp(0, 4).toDouble();
    final double indicatorAlignX = -1.0 + (clampedIndex * 0.5);

    return SizedBox(
      height: 88 + safeBottom,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          // Permukaan bilah krem #F1E7D1 bertonjolan lembut di tengah atas
          Positioned.fill(
            top: 16,
            child: CustomPaint(
              painter: _WarmCurvedNavPainter(
                activeSlot: clampedIndex,
                slotCount: 5,
              ),
            ),
          ),

          // Indikator aktif pil emas tipis yang bergeser di bawah tab terpilih
          Positioned(
            left: 0,
            right: 0,
            bottom: 4 + safeBottom,
            child: IgnorePointer(
              child: AnimatedOpacity(
                opacity: selectedIndex == 2 ? 0.0 : 1.0,
                duration: duration,
                child: AnimatedAlign(
                  alignment: Alignment(indicatorAlignX, 0),
                  duration: duration,
                  curve: BussnMotion.navSlideCurve,
                  child: FractionallySizedBox(
                    widthFactor: 0.2,
                    child: Center(
                      child: Container(
                        width: 24,
                        height: 3.5,
                        decoration: BoxDecoration(
                          color: BussnColors.primaryLip,
                          borderRadius: BussnRadius.pillAll,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Baris 5 tombol menu
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            bottom: safeBottom,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (int i = 0; i < BussnNavTab.values.length; i++)
                  Expanded(
                    child: i == 2
                        ? _CatatCenterButton(
                            isSelected: selectedIndex == 2,
                            onTap: onTapCatat,
                          )
                        : _NavSlotButton(
                            tab: BussnNavTab.values[i],
                            isSelected: selectedIndex == i,
                            onTap: () => onSelectTab(i),
                          ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NavSlotButton extends StatelessWidget {
  const _NavSlotButton({
    required this.tab,
    required this.isSelected,
    required this.onTap,
  });

  final BussnNavTab tab;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final duration = BussnMotion.duration(context, BussnMotion.navSlideDuration);

    return BussnPressable(
      onTap: onTap,
      semanticLabel: 'Menu ${tab.label}',
      child: SizedBox(
        height: 74,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            SizedBox(
              width: 48,
              height: 40,
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  if (isSelected)
                    Positioned(
                      top: -9,
                      child: SunburstGlow(
                        size: 56,
                        active: isSelected,
                      ),
                    ),
                  AnimatedContainer(
                    duration: duration,
                    curve: BussnMotion.navSlideCurve,
                    transform:
                        Matrix4.translationValues(0, isSelected ? -3 : 0, 0),
                    child: Icon(
                      isSelected ? tab.activeIcon : tab.icon,
                      size: isSelected ? 27 : 23,
                      color: isSelected
                          ? BussnColors.textPrimary
                          : BussnColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  tab.label,
                  maxLines: 1,
                  style: BussnTypography.caption12.copyWith(
                    fontSize: 11,
                    color: isSelected
                        ? BussnColors.textPrimary
                        : BussnColors.textMuted,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

/// Tombol tengah "Catat" menonjol berbentuk bulat keycap emas (ikon `Icons.add_rounded` tetap).
class _CatatCenterButton extends StatelessWidget {
  const _CatatCenterButton({
    required this.isSelected,
    required this.onTap,
  });

  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return BussnPressable(
      onTap: onTap,
      semanticLabel: 'Catat transaksi baru',
      child: SizedBox(
        height: 88,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                gradient: isSelected
                    ? BussnGradients.goldPressed
                    : BussnGradients.goldFace,
                shape: BoxShape.circle,
                border: Border.all(
                  color: BussnColors.surfaceNav,
                  width: 3.5,
                ),
                boxShadow: BussnShadows.keycap(
                  BussnColors.primaryLip,
                  pressed: isSelected,
                ),
              ),
              child: const Icon(
                Icons.add_rounded,
                size: 28,
                color: BussnColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'Catat',
                maxLines: 1,
                style: BussnTypography.caption12.copyWith(
                  fontSize: 11,
                  color: BussnColors.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

/// Melukis bilah bawah #F1E7D1 dengan tonjolan tengah melengkung & bayangan atas lembut.
class _WarmCurvedNavPainter extends CustomPainter {
  const _WarmCurvedNavPainter({
    required this.activeSlot,
    required this.slotCount,
  });

  final double activeSlot;
  final int slotCount;

  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width / 2;
    final bumpHalfWidth = math.min(size.width * 0.16, 58.0);
    const bumpHeight = 14.0;

    final path = Path()..moveTo(0, bumpHeight);

    final leftStart = (centerX - bumpHalfWidth).clamp(0.0, size.width);
    final rightEnd = (centerX + bumpHalfWidth).clamp(0.0, size.width);

    path
      ..lineTo(leftStart, bumpHeight)
      ..cubicTo(
        centerX - bumpHalfWidth * 0.50,
        bumpHeight,
        centerX - bumpHalfWidth * 0.36,
        0,
        centerX,
        0,
      )
      ..cubicTo(
        centerX + bumpHalfWidth * 0.36,
        0,
        centerX + bumpHalfWidth * 0.50,
        bumpHeight,
        rightEnd,
        bumpHeight,
      )
      ..lineTo(size.width, bumpHeight)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    // Bayangan atas lembut
    canvas.drawShadow(path, const Color(0x1C1F2430), 10, false);

    // Permukaan bilah krem hangat #F1E7D1
    canvas.drawPath(path, Paint()..color = BussnColors.surfaceNav);

    // Garis sorotan halus di tepi atas bilah
    final highlightPaint = Paint()
      ..color = BussnColors.surface.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawPath(path, highlightPaint);
  }

  @override
  bool shouldRepaint(covariant _WarmCurvedNavPainter oldDelegate) {
    return oldDelegate.activeSlot != activeSlot;
  }
}

/// Sheet Catat (naik dengan pegas halus 300 ms, radius 24 dp) dengan ilustrasi 3D clay.
Future<void> showCatatPreviewSheet(
  BuildContext context, {
  ValueChanged<String>? onPickOption,
}) {
  const optionArts = [
    BussnArt.receipt,
    BussnArt.cashRegister,
    BussnArt.wallet,
    BussnArt.ledgerBook,
    BussnArt.spreadsheet,
  ];

  return showBussnSheet<void>(
    context: context,
    builder: (sheetCtx) {
      return Container(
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
              Text(
                'Catat transaksi usahamu',
                style: BussnTypography.h3_20,
              ),
              const SizedBox(height: BussnSpacing.xs),
              Text(
                'Pilih cara catat yang paling cepat buat kamu sekarang.',
                style: BussnTypography.body14.copyWith(
                  color: BussnColors.textMuted,
                ),
              ),
              const SizedBox(height: BussnSpacing.lg),
              for (int i = 0; i < BussnDummy.catatOptions.length; i++) ...[
                if (i > 0) const SizedBox(height: BussnSpacing.sm + 2),
                _CatatOptionTile(
                  option: BussnDummy.catatOptions[i],
                  art: optionArts[i % optionArts.length],
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    onPickOption?.call(BussnDummy.catatOptions[i].title);
                  },
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

class _CatatOptionTile extends StatelessWidget {
  const _CatatOptionTile({
    required this.option,
    required this.art,
    required this.onTap,
  });

  final CatatOption option;
  final BussnArt art;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return BussnPressable(
      onTap: onTap,
      semanticLabel: option.title,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 3),
        child: Container(
          constraints: const BoxConstraints(minHeight: 62),
          padding: const EdgeInsets.symmetric(
            horizontal: BussnSpacing.lg,
            vertical: BussnSpacing.md,
          ),
          decoration: BoxDecoration(
            color: option.isPrimary ? null : BussnColors.surface,
            gradient: option.isPrimary ? BussnGradients.goldFace : null,
            borderRadius: BussnRadius.tileAll,
            border: option.isPrimary
                ? null
                : Border.all(color: BussnColors.hairline),
            boxShadow: option.isPrimary
                ? BussnShadows.keycap(BussnColors.primaryLip)
                : BussnShadows.keycap(BussnColors.creamLip, pressed: true),
          ),
          child: Row(
            children: [
              BussnIllustration(art: art, size: 48),
              const SizedBox(width: BussnSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      option.title,
                      style: BussnTypography.body14Medium.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      option.subtitle,
                      style: BussnTypography.caption12.copyWith(
                        color: option.isPrimary
                            ? BussnColors.textPrimary.withValues(alpha: 0.82)
                            : BussnColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: BussnColors.textPrimary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

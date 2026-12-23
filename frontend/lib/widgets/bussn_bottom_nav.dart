import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../data/dummy.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';

/// Item menu navigasi bawah 5 menu (PRD 6.2 & TASK_1.md).
enum BussnNavTab {
  beranda('Beranda', Icons.home_outlined, Icons.home_outlined),
  laporan('Laporan', Icons.bar_chart_rounded, Icons.bar_chart_rounded),
  catat('Catat', Icons.add_rounded, Icons.add_rounded),
  diagnosis('Diagnosis', Icons.assignment_outlined, Icons.assignment_turned_in_outlined),
  profil('Profil', Icons.person_outline_rounded, Icons.person_outline_rounded);

  const BussnNavTab(this.label, this.icon, this.activeIcon);

  final String label;
  final IconData icon;
  final IconData activeIcon;
}

/// Navigasi bawah 5 menu yang memadukan bahasa visual gambar acuan
/// (bilah krem #F1E7D1, ikon outline gelap #1F2430, tonjolan melengkung & aura sinar emas #FFE093)
/// dengan tombol tengah Catat menonjol dan indikator aktif yang bergeser mulus.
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
    // Align x dari -1.0 (tab 0) ke +1.0 (tab 4)
    final double clampedIndex = selectedIndex.clamp(0, 4).toDouble();
    final double indicatorAlignX = -1.0 + (clampedIndex * 0.5);

    return SizedBox(
      height: 86 + safeBottom,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          // Permukaan bilah krem #F1E7D1 dengan kurva tonjolan bergeser mengikuti tab aktif
          Positioned.fill(
            top: 16,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: clampedIndex),
              duration: duration,
              curve: BussnMotion.navSlideCurve,
              builder: (context, animatedIndex, _) {
                return CustomPaint(
                  painter: _WarmCurvedNavPainter(
                    activeSlot: animatedIndex,
                    slotCount: 5,
                  ),
                );
              },
            ),
          ),

          // Indikator aktif pil emas yang bergeser di bawah tab terpilih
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
                          color: BussnColors.primaryPressed,
                          borderRadius: BussnRadius.pillAll,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Baris 5 tombol menu (sejajar pada garis dasar label yang sama)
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
        height: 70,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            AnimatedContainer(
              duration: duration,
              curve: BussnMotion.navSlideCurve,
              transform: Matrix4.translationValues(0, isSelected ? -5 : 0, 0),
              child: Icon(
                isSelected ? tab.activeIcon : tab.icon,
                size: isSelected ? 28 : 24,
                color: isSelected
                    ? BussnColors.textPrimary
                    : BussnColors.textMuted,
              ),
            ),
            const SizedBox(height: 3),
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
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 11),
          ],
        ),
      ),
    );
  }
}

/// Tombol tengah "Catat" menonjol berbentuk bulat emas #F5C242 dengan bingkai krem #F1E7D1.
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
        height: 86,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: isSelected
                    ? BussnColors.primaryPressed
                    : BussnColors.primary,
                shape: BoxShape.circle,
                border: Border.all(
                  color: BussnColors.surfaceNav,
                  width: 3.5,
                ),
                boxShadow: BussnShadows.button,
              ),
              child: const Icon(
                Icons.add_rounded,
                size: 28,
                color: BussnColors.textPrimary,
              ),
            ),
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'Catat',
                maxLines: 1,
                style: BussnTypography.caption12.copyWith(
                  fontSize: 11,
                  color: BussnColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 11),
          ],
        ),
      ),
    );
  }
}

/// Melukis bilah bawah #F1E7D1 dengan kurva bukit melengkung & aura sinar emas #FFE093
/// yang bergeser ke posisi tab aktif (mengacu 201637.png, 201423.png, 201715.png).
class _WarmCurvedNavPainter extends CustomPainter {
  const _WarmCurvedNavPainter({
    required this.activeSlot,
    required this.slotCount,
  });

  final double activeSlot;
  final int slotCount;

  @override
  void paint(Canvas canvas, Size size) {
    final slotWidth = size.width / slotCount;
    final centerX = (activeSlot + 0.5) * slotWidth;
    final bumpHalfWidth = math.min(slotWidth * 0.62, 48.0);
    const bumpHeight = 14.0;

    final path = Path()..moveTo(0, bumpHeight);

    final leftStart = (centerX - bumpHalfWidth).clamp(0.0, size.width);
    final rightEnd = (centerX + bumpHalfWidth).clamp(0.0, size.width);

    path
      ..lineTo(leftStart, bumpHeight)
      ..cubicTo(
        centerX - bumpHalfWidth * 0.48,
        bumpHeight,
        centerX - bumpHalfWidth * 0.36,
        0,
        centerX,
        0,
      )
      ..cubicTo(
        centerX + bumpHalfWidth * 0.36,
        0,
        centerX + bumpHalfWidth * 0.48,
        bumpHeight,
        rightEnd,
        bumpHeight,
      )
      ..lineTo(size.width, bumpHeight)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    // Bayangan lembut di tepi atas bilah
    canvas.drawShadow(path, const Color(0x1E1F2430), 8, false);

    // Permukaan bilah krem hangat #F1E7D1
    canvas.drawPath(path, Paint()..color = BussnColors.surfaceNav);

    // Aura sinar emas lembut #FFE093 tepat di belakang tab aktif (seperti 201637.png)
    canvas.save();
    canvas.clipPath(path);
    final glowRect = Rect.fromCircle(
      center: Offset(centerX, bumpHeight + 16),
      radius: 34,
    );
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          BussnColors.primarySoft.withValues(alpha: 0.85),
          BussnColors.primarySoft.withValues(alpha: 0.0),
        ],
      ).createShader(glowRect);
    canvas.drawCircle(Offset(centerX, bumpHeight + 16), 34, glowPaint);

    // Garis sinar halus bergaya matahari di belakang ikon aktif
    final rayPaint = Paint()
      ..color = BussnColors.primary.withValues(alpha: 0.35)
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;
    for (final angle in [-2.4, -1.9, -1.25, -0.75]) {
      final start = Offset(
        centerX + math.cos(angle) * 14,
        bumpHeight + 16 + math.sin(angle) * 14,
      );
      final end = Offset(
        centerX + math.cos(angle) * 26,
        bumpHeight + 16 + math.sin(angle) * 26,
      );
      canvas.drawLine(start, end, rayPaint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _WarmCurvedNavPainter oldDelegate) {
    return oldDelegate.activeSlot != activeSlot;
  }
}

/// Pratinjau Sheet Catat (naik dengan pegas halus 300 ms, radius 24 dp).
Future<void> showCatatPreviewSheet(
  BuildContext context, {
  ValueChanged<String>? onPickOption,
}) {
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
                if (i > 0) const SizedBox(height: BussnSpacing.sm),
                _CatatOptionTile(
                  option: BussnDummy.catatOptions[i],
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
    required this.onTap,
  });

  final CatatOption option;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return BussnPressable(
      onTap: onTap,
      semanticLabel: option.title,
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(
          horizontal: BussnSpacing.lg,
          vertical: BussnSpacing.md,
        ),
        decoration: BoxDecoration(
          color: option.isPrimary
              ? BussnColors.primary
              : BussnColors.surface,
          borderRadius: BussnRadius.tileAll,
          border: Border.all(
            color: option.isPrimary
                ? BussnColors.primaryPressed
                : BussnColors.border,
          ),
          boxShadow: option.isPrimary ? BussnShadows.button : const [],
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: option.isPrimary
                    ? BussnColors.bgWarm
                    : BussnColors.primarySoft,
                borderRadius: BussnRadius.chipAll,
              ),
              child: Icon(
                option.icon,
                color: BussnColors.textPrimary,
                size: 22,
              ),
            ),
            const SizedBox(width: BussnSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    option.title,
                    style: BussnTypography.body14Medium.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    option.subtitle,
                    style: BussnTypography.caption12.copyWith(
                      color: option.isPrimary
                          ? BussnColors.textPrimary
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
    );
  }
}

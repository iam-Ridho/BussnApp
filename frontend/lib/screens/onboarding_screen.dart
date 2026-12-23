import 'dart:math' as math;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../data/dummy.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';
import '../widgets/bussn_background.dart';
import '../widgets/bussn_button.dart';

/// Onboarding 3 layar dengan ilustrasi CustomPainter, indikator geser animasi,
/// dan tombol Lewati di setiap layar (TASK_2.md langkah 1 & PRD A-01).
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  bool get _isLast => _currentIndex == BussnDummy.onboardingSlides.length - 1;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToPage(int index) {
    setState(() => _currentIndex = index);
    final reduced = BussnMotion.isReduced(context);
    if (reduced) {
      _pageController.jumpToPage(index);
    } else {
      _pageController.animateToPage(
        index,
        duration: BussnMotion.pageTransitionDuration,
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _goToLogin() {
    context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final slides = BussnDummy.onboardingSlides;
    final duration = BussnMotion.duration(
      context,
      BussnMotion.pageTransitionDuration,
    );

    return Scaffold(
      body: BussnWarmCanvas(
        child: SafeArea(
          child: Column(
            children: [
              // Baris atas: Logo + Tombol Lewati (selalu ada di setiap layar, min 48 dp)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  BussnSpacing.page,
                  BussnSpacing.sm,
                  BussnSpacing.md,
                  BussnSpacing.xs,
                ),
                child: Row(
                  children: [
                    const Expanded(child: BussnLogo()),
                    BussnPressable(
                      onTap: _goToLogin,
                      semanticLabel: 'Lewati pengenalan ke layar masuk',
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minHeight: BussnSpacing.touchMin,
                          minWidth: BussnSpacing.touchMin,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: BussnSpacing.md,
                          ),
                          child: Center(
                            widthFactor: 1.0,
                            child: Text(
                              'Lewati',
                              style: BussnTypography.body14Medium.copyWith(
                                color: BussnColors.textAccentLink,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Konten 3 layar yang bisa digeser
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: slides.length,
                  onPageChanged: (idx) => setState(() => _currentIndex = idx),
                  itemBuilder: (context, index) {
                    final slide = slides[index];
                    return LayoutBuilder(
                      builder: (context, constraints) {
                        return SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(
                            horizontal: BussnSpacing.page,
                            vertical: BussnSpacing.md,
                          ),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: (constraints.maxHeight - 24).clamp(
                                0.0,
                                double.infinity,
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                // Ilustrasi vektor CustomPainter bergaya 201637.png
                                Container(
                                  width: 220,
                                  height: 176,
                                  decoration: BoxDecoration(
                                    color: BussnColors.primarySoft,
                                    borderRadius: BorderRadius.circular(28),
                                    boxShadow: BussnShadows.card,
                                  ),
                                  child: Center(
                                    child: CustomPaint(
                                      size: const Size(160, 128),
                                      painter: _OnboardingIllustrationPainter(
                                        slideIndex: index,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: BussnSpacing.xl),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: BussnSpacing.md,
                                    vertical: BussnSpacing.xs + 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: BussnColors.surfaceInput,
                                    borderRadius: BussnRadius.pillAll,
                                    border: Border.all(
                                      color: BussnColors.border,
                                    ),
                                  ),
                                  child: Text(
                                    slide.badge,
                                    style: BussnTypography.caption12.copyWith(
                                      color: BussnColors.textPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: BussnSpacing.md),
                                Text(
                                  slide.title,
                                  textAlign: TextAlign.center,
                                  style: BussnTypography.h2_24,
                                ),
                                const SizedBox(height: BussnSpacing.md),
                                Text(
                                  slide.description,
                                  textAlign: TextAlign.center,
                                  style: BussnTypography.body14.copyWith(
                                    color: BussnColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),

              // Indikator geser + Tombol navigasi bawah
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  BussnSpacing.page,
                  BussnSpacing.sm,
                  BussnSpacing.page,
                  BussnSpacing.page,
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (int i = 0; i < slides.length; i++) ...[
                          if (i > 0) const SizedBox(width: BussnSpacing.sm),
                          AnimatedContainer(
                            duration: duration,
                            curve: Curves.easeOutCubic,
                            width: _currentIndex == i ? 34 : 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: _currentIndex == i
                                  ? BussnColors.primary
                                  : BussnColors.track,
                              borderRadius: BussnRadius.pillAll,
                              border: _currentIndex == i
                                  ? Border.all(
                                      color: BussnColors.primaryPressed,
                                    )
                                  : null,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: BussnSpacing.lg),
                    Row(
                      children: [
                        if (_currentIndex > 0) ...[
                          Expanded(
                            flex: 2,
                            child: BussnButton(
                              label: 'Kembali',
                              variant: BussnButtonVariant.secondaryDark,
                              onPressed: () => _goToPage(_currentIndex - 1),
                            ),
                          ),
                          const SizedBox(width: BussnSpacing.md),
                        ],
                        Expanded(
                          flex: 3,
                          child: BussnButton(
                            label: _isLast ? 'Mulai sekarang' : 'Lanjut',
                            trailingIcon: Icons.arrow_forward_rounded,
                            onPressed: _isLast
                                ? _goToLogin
                                : () => _goToPage(_currentIndex + 1),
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
      ),
    );
  }
}

/// 3 ilustrasi CustomPainter bergaya vektor garis #1F2430 + aksen emas #F5C242
/// yang konsisten dengan ilustrasi 4 aspek pada 201637.png.
class _OnboardingIllustrationPainter extends CustomPainter {
  const _OnboardingIllustrationPainter({required this.slideIndex});

  final int slideIndex;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = BussnColors.textPrimary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final whiteFill = Paint()..color = BussnColors.surface;
    final goldFill = Paint()..color = BussnColors.primary;
    final amberFill = Paint()..color = BussnColors.amberCard;
    final sparkPaint = Paint()
      ..color = BussnColors.primaryPressed
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    // Garis kilau khas ilustrasi 201637.png
    canvas.drawLine(const Offset(10, 44), const Offset(20, 48), sparkPaint);
    canvas.drawLine(const Offset(8, 62), const Offset(18, 62), sparkPaint);
    canvas.drawLine(const Offset(140, 26), const Offset(150, 20), sparkPaint);
    canvas.drawLine(const Offset(144, 42), const Offset(152, 42), sparkPaint);

    if (slideIndex == 0) {
      // Slide 1: Struk belanja + bingkai pindai + centang emas
      final receipt = Path()
        ..moveTo(46, 18)
        ..lineTo(114, 18)
        ..lineTo(114, 108)
        ..lineTo(104, 100)
        ..lineTo(94, 108)
        ..lineTo(84, 100)
        ..lineTo(74, 108)
        ..lineTo(64, 100)
        ..lineTo(54, 108)
        ..lineTo(46, 100)
        ..close();
      canvas.drawPath(receipt, whiteFill);
      canvas.drawPath(receipt, stroke);

      // Header & baris struk
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(56, 30, 48, 12),
          const Radius.circular(4),
        ),
        goldFill,
      );
      canvas.drawLine(const Offset(58, 54), const Offset(96, 54), stroke);
      canvas.drawLine(const Offset(58, 66), const Offset(102, 66), stroke);
      canvas.drawLine(const Offset(58, 78), const Offset(88, 78), stroke);

      // Bingkai sudut kamera pindai
      final framePaint = Paint()
        ..color = BussnColors.amberCard
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round;
      canvas.drawPath(
        Path()
          ..moveTo(32, 34)
          ..lineTo(32, 16)
          ..lineTo(50, 16),
        framePaint,
      );
      canvas.drawPath(
        Path()
          ..moveTo(110, 16)
          ..lineTo(128, 16)
          ..lineTo(128, 34),
        framePaint,
      );
      canvas.drawPath(
        Path()
          ..moveTo(32, 92)
          ..lineTo(32, 110)
          ..lineTo(50, 110),
        framePaint,
      );
      canvas.drawPath(
        Path()
          ..moveTo(110, 110)
          ..lineTo(128, 110)
          ..lineTo(128, 92),
        framePaint,
      );

      // Lencana centang
      canvas.drawCircle(const Offset(118, 86), 16, goldFill);
      canvas.drawCircle(const Offset(118, 86), 16, stroke);
      canvas.drawPath(
        Path()
          ..moveTo(111, 86)
          ..lineTo(116, 91)
          ..lineTo(126, 80),
        stroke,
      );
    } else if (slideIndex == 1) {
      // Slide 2: Cincin skor 360 derajat + kartu ringkasan
      final card = RRect.fromRectAndRadius(
        const Rect.fromLTWH(28, 18, 104, 94),
        const Radius.circular(16),
      );
      canvas.drawRRect(card, whiteFill);
      canvas.drawRRect(card, stroke);

      const center = Offset(80, 62);
      const r = 28.0;
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..color = BussnColors.track
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8,
      );
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: r),
        -math.pi / 2,
        math.pi * 1.48,
        false,
        Paint()
          ..color = BussnColors.primary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8
          ..strokeCap = StrokeCap.round,
      );

      // Ikon bintang/tanda naik di tengah cincin
      canvas.drawPath(
        Path()
          ..moveTo(69, 68)
          ..lineTo(77, 60)
          ..lineTo(82, 65)
          ..lineTo(92, 54),
        stroke,
      );
      canvas.drawPath(
        Path()
          ..moveTo(85, 54)
          ..lineTo(92, 54)
          ..lineTo(92, 61),
        stroke,
      );

      // Pil status bawah
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(56, 96, 48, 10),
          const Radius.circular(5),
        ),
        amberFill,
      );
    } else {
      // Slide 3: Grafik batang naik + panah pertumbuhan + target
      final bars = [
        const Rect.fromLTWH(34, 82, 16, 26),
        const Rect.fromLTWH(58, 66, 16, 42),
        const Rect.fromLTWH(82, 50, 16, 58),
      ];
      for (final b in bars) {
        final rr = RRect.fromRectAndRadius(b, const Radius.circular(4));
        canvas.drawRRect(rr, goldFill);
        canvas.drawRRect(rr, stroke);
      }

      // Garis dasar
      canvas.drawLine(const Offset(26, 108), const Offset(132, 108), stroke);

      // Panah melengkung ke atas
      final arrow = Path()
        ..moveTo(34, 62)
        ..quadraticBezierTo(68, 54, 104, 24);
      canvas.drawPath(arrow, stroke);
      canvas.drawPath(
        Path()
          ..moveTo(94, 23)
          ..lineTo(105, 23)
          ..lineTo(104, 34),
        stroke,
      );

      // Lencana target bulat kanan
      canvas.drawCircle(const Offset(118, 84), 18, whiteFill);
      canvas.drawCircle(const Offset(118, 84), 18, stroke);
      canvas.drawCircle(const Offset(118, 84), 10, amberFill);
      canvas.drawCircle(const Offset(118, 84), 4, Paint()..color = BussnColors.textPrimary);
    }
  }

  @override
  bool shouldRepaint(covariant _OnboardingIllustrationPainter oldDelegate) {
    return oldDelegate.slideIndex != slideIndex;
  }
}

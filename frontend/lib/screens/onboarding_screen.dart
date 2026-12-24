import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../data/dummy.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';
import '../widgets/bussn_background.dart';
import '../widgets/bussn_button.dart';
import '../widgets/bussn_illustration.dart';

/// Onboarding 3 layar dengan ilustrasi 3D clay besar (~196 dp) + contact shadow,
/// progres pil melebar ala 201602.png, dan tombol Lewati di setiap layar.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  static const _slideArts = [
    BussnArt.ledgerBook,
    BussnArt.receipt,
    BussnArt.chartUp,
  ];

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
    final reduced = BussnMotion.isReduced(context);

    return Scaffold(
      body: BussnWarmCanvas(
        rays: BussnRays.topRight,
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
                    final art = _slideArts[index % _slideArts.length];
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
                                // Ilustrasi 3D clay besar dengan masuk 1 kali (fade+scale+slideY)
                                TweenAnimationBuilder<double>(
                                  key: ValueKey('onb-art-$index-$_currentIndex'),
                                  tween: Tween<double>(
                                    begin: reduced ? 1.0 : 0.0,
                                    end: 1.0,
                                  ),
                                  duration: BussnMotion.oneShot(context, 300),
                                  curve: Curves.easeOutBack,
                                  builder: (context, v, child) {
                                    final c = v.clamp(0.0, 1.0);
                                    return Opacity(
                                      opacity: c,
                                      child: Transform.translate(
                                        offset: Offset(0, (1 - c) * 14),
                                        child: Transform.scale(
                                          scale: 0.94 + (0.06 * v),
                                          child: child,
                                        ),
                                      ),
                                    );
                                  },
                                  child: BussnIllustration(
                                    art: art,
                                    size: 192,
                                    contactShadow: true,
                                  ),
                                ),
                                const SizedBox(height: BussnSpacing.lg),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: BussnSpacing.md,
                                    vertical: BussnSpacing.xs + 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: BussnColors.primarySoft,
                                    borderRadius: BussnRadius.pillAll,
                                    boxShadow: BussnShadows.tile,
                                  ),
                                  child: Text(
                                    slide.badge,
                                    style: BussnTypography.caption12.copyWith(
                                      color: BussnColors.textPrimary,
                                      fontWeight: FontWeight.w800,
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

              // Progres pil ala 201602.png (putih berbayang, aktif emas melebar) + Tombol bawah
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
                            width: _currentIndex == i ? 42 : 16,
                            height: 10,
                            decoration: BoxDecoration(
                              color: _currentIndex == i
                                  ? BussnColors.primary
                                  : BussnColors.surface,
                              borderRadius: BussnRadius.pillAll,
                              boxShadow: _currentIndex == i
                                  ? [
                                      const BoxShadow(
                                        color: BussnColors.primaryLip,
                                        offset: Offset(0, 2),
                                        blurRadius: 0,
                                      ),
                                    ]
                                  : BussnShadows.tile,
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

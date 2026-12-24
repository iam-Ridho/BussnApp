import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../state/app_providers.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';
import '../widgets/bussn_background.dart';
import '../widgets/bussn_button.dart';
import '../widgets/bussn_sunburst.dart';

/// Layar Splash pembuka BussnApp dengan sinar split, SunburstGlow satu kali di belakang logo,
/// dan wordmark fade-up lembut. Berpindah otomatis ke /beranda atau /onboarding.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key, this.autoNavigate = true});

  final bool autoNavigate;

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _timer;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = BussnMotion.isReduced(context);
    if (reduced) {
      _controller.value = 1.0;
    } else if (!_controller.isAnimating && _controller.value == 0) {
      _controller.forward();
    }

    if (widget.autoNavigate && _timer == null) {
      _timer = Timer(
        reduced
            ? const Duration(milliseconds: 700)
            : const Duration(milliseconds: 1400),
        _goNext,
      );
    }
  }

  void _goNext() {
    if (!mounted || _navigated) return;
    _navigated = true;
    final auth = ref.read(bussnAppProvider).auth;
    if (auth.isLoggedIn) {
      context.go(auth.hasCompletedSetup ? '/beranda' : '/setup');
    } else {
      context.go('/onboarding');
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fade = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );

    return Scaffold(
      body: BussnWarmCanvas(
        rays: BussnRays.split,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(BussnSpacing.page),
            child: Column(
              children: [
                const Spacer(),
                FadeTransition(
                  opacity: fade,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.06),
                      end: Offset.zero,
                    ).animate(fade),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 176,
                          height: 176,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              const SunburstGlow(
                                size: 176,
                                active: true,
                                animateOnMount: true,
                              ),
                              Container(
                                width: 98,
                                height: 98,
                                decoration: BoxDecoration(
                                  color: BussnColors.surface,
                                  borderRadius: BorderRadius.circular(28),
                                  boxShadow: BussnShadows.keycap(
                                    BussnColors.creamLip,
                                  ),
                                ),
                                child: const Center(
                                  child: BussnLogo(
                                    iconSize: 54,
                                    showWordmark: false,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: BussnSpacing.md),
                        Text(
                          'BussnApp',
                          style: BussnTypography.h1_32,
                        ),
                        const SizedBox(height: BussnSpacing.sm),
                        Text(
                          'Pemandu kesiapan usaha mandiri\nuntuk UMKM Indonesia',
                          textAlign: TextAlign.center,
                          style: BussnTypography.body14.copyWith(
                            color: BussnColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                BussnButton(
                  label: 'Mulai',
                  trailingIcon: Icons.arrow_forward_rounded,
                  onPressed: _goNext,
                ),
                const SizedBox(height: BussnSpacing.sm),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

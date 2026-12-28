import 'dart:math' as math;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../data/dummy.dart';
import '../data/remote/api_client.dart';
import '../state/app_providers.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';
import '../widgets/bussn_background.dart';
import '../widgets/bussn_button.dart';
import '../widgets/bussn_illustration.dart';
import '../widgets/demo_mode_bar.dart';

enum LoginViewState { normal, galat, terkunci }

/// Layar Masuk (Login) mengikuti 3 keadaan pada Screenshot 2026-12-23 195143.png:
/// Normal, Galat, dan Akun Terkunci Sementara. Tetap memakai SingleChildScrollView.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({
    super.key,
    this.initialState = LoginViewState.normal,
  });

  final LoginViewState initialState;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  late LoginViewState _viewState;
  late final TextEditingController _emailController;
  late final TextEditingController _passwordController;
  bool _obscurePassword = true;
  bool _submitting = false;
  String? _errorDetail;

  @override
  void initState() {
    super.initState();
    _viewState = widget.initialState;
    _emailController = TextEditingController(
      text: useDemoMode ? BussnDummy.sampleEmail : '',
    );
    _passwordController = TextEditingController(
      text: useDemoMode ? 'usahamaju2026' : '',
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _onSubmit() async {
    if (_viewState == LoginViewState.terkunci || _submitting) return;

    setState(() {
      _submitting = true;
      _errorDetail = null;
    });

    try {
      final result = await ref.read(bussnAppProvider.notifier).login(
            email: _emailController.text,
            password: _passwordController.text,
          );

      if (!mounted) return;
      setState(() => _submitting = false);

      if (!result.success) {
        setState(() {
          _viewState =
              result.locked ? LoginViewState.terkunci : LoginViewState.galat;
          _errorDetail =
              result.errorMessage ?? 'Email atau kata sandi tidak sesuai';
        });
        return;
      }

      setState(() => _viewState = LoginViewState.normal);
      context.go(result.needsSetup ? '/setup' : '/beranda');
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _viewState = LoginViewState.galat;
        _errorDetail = 'Gagal terhubung ke server. Periksa koneksi dan coba lagi.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isError = _viewState == LoginViewState.galat;
    final isLocked = _viewState == LoginViewState.terkunci;
    final hasAccentBorder = isError;

    final stateIdx = switch (_viewState) {
      LoginViewState.normal => 0,
      LoginViewState.galat => 1,
      LoginViewState.terkunci => 2,
    };

    return Scaffold(
      backgroundColor: BussnColors.bgWarm,
      resizeToAvoidBottomInset: true,
      body: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header putih + gugus bunga 4 kelopak emas kanan atas persis 195143.png
                    AuthFloralHeader(
                      title: isLocked
                          ? 'Akun terkunci sementara'
                          : 'Selamat datang',
                      subtitle: isLocked
                          ? 'Login belum dapat dilakukan saat ini.'
                          : 'Masuk untuk melanjutkan ke BussnApp.',
                    ),

                    // Panel form krem hangat #F7F3EA melengkung di atas
                    Expanded(
                      child: ColoredBox(
                        color: BussnColors.surface,
                        child: Container(
                          decoration: const BoxDecoration(
                            color: BussnColors.bgWarm,
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(28),
                            ),
                          ),
                          padding: const EdgeInsets.fromLTRB(
                            BussnSpacing.page,
                            BussnSpacing.lg,
                            BussnSpacing.page,
                            BussnSpacing.xl,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (useDemoMode)
                                // Bar simulasi ramping satu baris (menggantikan 3 chip gemuk)
                                DemoModeBar(
                                  label: 'Simulasi',
                                  options: const ['Normal', 'Galat', 'Terkunci'],
                                  selectedIndex: stateIdx,
                                  onSelect: (i) {
                                    const states = [
                                      LoginViewState.normal,
                                      LoginViewState.galat,
                                      LoginViewState.terkunci,
                                    ];
                                    setState(() => _viewState = states[i]);
                                  },
                                ),

                              if (isLocked) ...[
                                const SizedBox(height: BussnSpacing.md),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(BussnSpacing.lg),
                                  decoration: BoxDecoration(
                                    color: BussnColors.surfaceInput,
                                    borderRadius: BussnRadius.inputAll,
                                    border: Border.all(
                                      color: BussnColors.primaryPressed,
                                      width: 1.4,
                                    ),
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const BussnIllustration(
                                        art: BussnArt.padlock,
                                        size: 40,
                                      ),
                                      const SizedBox(width: BussnSpacing.md),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Terlalu banyak percobaan',
                                              style: BussnTypography
                                                  .body14Medium
                                                  .copyWith(
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              'Kamu telah melakukan 5 kali percobaan login salah berturut-turut.',
                                              style: BussnTypography.caption12
                                                  .copyWith(
                                                color: BussnColors.textPrimary,
                                              ),
                                            ),
                                            const SizedBox(height: 6),
                                            Text(
                                              'Akun terkunci selama 15 menit.',
                                              style: BussnTypography.caption12
                                                  .copyWith(
                                                color: BussnColors.textPrimary,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],

                              const SizedBox(height: BussnSpacing.lg),

                              Text('Email', style: BussnTypography.body14Medium),
                              const SizedBox(height: BussnSpacing.sm),
                              TextFormField(
                                controller: _emailController,
                                enabled: !isLocked,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                style: BussnTypography.body14Medium,
                                decoration: InputDecoration(
                                  hintText: 'nama@gmail.com',
                                  fillColor: isLocked
                                      ? BussnColors.neutralDisabled
                                      : BussnColors.surfaceInput,
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BussnRadius.inputAll,
                                    borderSide: BorderSide(
                                      color: hasAccentBorder
                                          ? BussnColors.primaryPressed
                                          : BussnColors.border,
                                      width: hasAccentBorder ? 1.6 : 1.0,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BussnRadius.inputAll,
                                    borderSide: const BorderSide(
                                      color: BussnColors.primaryPressed,
                                      width: 2.0,
                                    ),
                                  ),
                                ),
                              ),

                              const SizedBox(height: BussnSpacing.lg),

                              Text(
                                'Kata Sandi',
                                style: BussnTypography.body14Medium,
                              ),
                              const SizedBox(height: BussnSpacing.sm),
                              TextFormField(
                                controller: _passwordController,
                                enabled: !isLocked,
                                obscureText: _obscurePassword,
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => _onSubmit(),
                                style: BussnTypography.body14Medium,
                                decoration: InputDecoration(
                                  hintText: 'Masukkan kata sandi',
                                  fillColor: isLocked
                                      ? BussnColors.neutralDisabled
                                      : BussnColors.surfaceInput,
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BussnRadius.inputAll,
                                    borderSide: BorderSide(
                                      color: hasAccentBorder
                                          ? BussnColors.primaryPressed
                                          : BussnColors.border,
                                      width: hasAccentBorder ? 1.6 : 1.0,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BussnRadius.inputAll,
                                    borderSide: const BorderSide(
                                      color: BussnColors.primaryPressed,
                                      width: 2.0,
                                    ),
                                  ),
                                  suffixIcon: BussnPressable(
                                    onTap: () => setState(
                                      () =>
                                          _obscurePassword = !_obscurePassword,
                                    ),
                                    semanticLabel: _obscurePassword
                                        ? 'Lihat kata sandi'
                                        : 'Sembunyikan kata sandi',
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        minWidth: BussnSpacing.touchMin,
                                        minHeight: BussnSpacing.touchMin,
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: BussnSpacing.md,
                                        ),
                                        child: Center(
                                          widthFactor: 1.0,
                                          child: Text(
                                            _obscurePassword ? 'Lihat' : 'Tutup',
                                            style: BussnTypography.caption12
                                                .copyWith(
                                              color: BussnColors.textPrimary,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),

                              if (isError || isLocked) ...[
                                const SizedBox(height: BussnSpacing.md),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Padding(
                                      padding: EdgeInsets.only(top: 2),
                                      child: Icon(
                                        Icons.error_outline_rounded,
                                        size: 16,
                                        color: BussnColors.scoreRedText,
                                      ),
                                    ),
                                    const SizedBox(width: BussnSpacing.xs),
                                    Expanded(
                                      child: Text(
                                        _errorDetail ??
                                            'Email atau kata sandi tidak sesuai',
                                        style: BussnTypography.body14Medium
                                            .copyWith(
                                          color: BussnColors.scoreRedText,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],

                              const SizedBox(height: BussnSpacing.xl),

                              BussnButton(
                                label: isLocked
                                    ? 'Coba lagi setelah 15 menit'
                                    : isError
                                        ? 'Coba masuk lagi'
                                        : 'Masuk',
                                isLoading: _submitting,
                                onPressed: (isLocked || _submitting)
                                    ? null
                                    : _onSubmit,
                              ),

                              const SizedBox(height: BussnSpacing.md),

                              Center(
                                child: BussnPressable(
                                  onTap: () => context.push('/daftar'),
                                  semanticLabel: 'Belum punya akun? Daftar',
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      minHeight: BussnSpacing.touchMin,
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: BussnSpacing.sm,
                                      ),
                                      child: Wrap(
                                        alignment: WrapAlignment.center,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        spacing: BussnSpacing.xs,
                                        children: [
                                          Text(
                                            'Belum punya akun?',
                                            style: BussnTypography.body14,
                                          ),
                                          Text(
                                            'Daftar',
                                            style: BussnTypography.body14Medium
                                                .copyWith(
                                              color: BussnColors.textAccentLink,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),

                              const SizedBox(height: BussnSpacing.md),
                              Container(height: 1, color: BussnColors.hairline),
                              const SizedBox(height: BussnSpacing.md),

                              Text(
                                'Informasi keamanan',
                                style: BussnTypography.caption12.copyWith(
                                  color: BussnColors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: BussnSpacing.xs),
                              Text(
                                'Akun terkunci sementara setelah 5 kali percobaan login salah berturut-turut.',
                                style: BussnTypography.caption12,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Header layar Masuk & Daftar dengan latar putih + gugus bunga 4 kelopak emas
/// di kanan atas (mengacu langsung pada Screenshot 2026-12-23 195143.png).
class AuthFloralHeader extends StatelessWidget {
  const AuthFloralHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.showBack = false,
  });

  final String title;
  final String subtitle;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;

    return Container(
      color: BussnColors.surface,
      child: Stack(
        children: [
          const Positioned(
            top: 0,
            right: 0,
            bottom: 0,
            width: 156,
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(painter: _AuthFloralPainter()),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              BussnSpacing.page,
              topPad + BussnSpacing.md,
              BussnSpacing.page,
              BussnSpacing.xl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (showBack) ...[
                      BussnPressable(
                        onTap: () => context.canPop()
                            ? context.pop()
                            : context.go('/login'),
                        semanticLabel: 'Kembali',
                        child: const SizedBox(
                          width: BussnSpacing.touchMin,
                          height: BussnSpacing.touchMin,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Icon(
                              Icons.arrow_back_rounded,
                              color: BussnColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ],
                    const Expanded(child: BussnLogo()),
                  ],
                ),
                const SizedBox(height: BussnSpacing.lg),
                Padding(
                  padding: const EdgeInsets.only(right: 76),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: BussnTypography.h2_24),
                      const SizedBox(height: BussnSpacing.xs),
                      Text(
                        subtitle,
                        style: BussnTypography.body14.copyWith(
                          color: BussnColors.textMuted,
                        ),
                      ),
                    ],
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

class _AuthFloralPainter extends CustomPainter {
  const _AuthFloralPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final goldMain = Paint()
      ..color = BussnColors.primary.withValues(alpha: 0.72);
    final goldSoft = Paint()
      ..color = BussnColors.primarySoft.withValues(alpha: 0.90);
    final goldMid = Paint()
      ..color = BussnColors.primary.withValues(alpha: 0.45);

    void drawFlower(
      Offset center,
      double petalLen,
      double petalWidth,
      double tilt,
      Paint p,
    ) {
      for (int i = 0; i < 4; i++) {
        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.rotate((i * math.pi / 2) + tilt);
        final path = Path()
          ..moveTo(0, 0)
          ..cubicTo(
            petalWidth * 0.9,
            -petalLen * 0.25,
            petalWidth,
            -petalLen * 0.75,
            0,
            -petalLen,
          )
          ..cubicTo(
            -petalWidth,
            -petalLen * 0.75,
            -petalWidth * 0.9,
            -petalLen * 0.25,
            0,
            0,
          )
          ..close();
        canvas.drawPath(path, p);
        canvas.restore();
      }
    }

    drawFlower(Offset(size.width * 0.56, size.height * 0.34), 34, 13, 0.78, goldSoft);
    drawFlower(Offset(size.width * 0.96, size.height * 0.56), 52, 20, 0.62, goldMain);
    drawFlower(Offset(size.width * 0.58, size.height * 0.80), 18, 7.5, 0.78, goldMid);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

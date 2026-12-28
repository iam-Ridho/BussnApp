import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../data/remote/api_client.dart';
import '../state/app_providers.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';
import '../widgets/bussn_button.dart';
import 'login_screen.dart';

/// Layar Daftar dengan dua persetujuan privasi terpisah (TASK_2.md langkah 2 & PRD A-03).
/// Terhubung ke AuthProfileRepository via Riverpod.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final TextEditingController _nameController = TextEditingController(
    text: useDemoMode ? 'Said Pratama' : '',
  );
  final TextEditingController _emailController = TextEditingController(
    text: useDemoMode ? 'said.usaha@gmail.com' : '',
  );
  final TextEditingController _passwordController = TextEditingController(
    text: useDemoMode ? 'usahamaju2026' : '',
  );

  bool _obscurePassword = true;
  bool _consentCoreData = false;
  bool _consentAiOptional = false;
  String? _formError;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _onRegister() async {
    if (!_consentCoreData) {
      setState(() {
        _formError =
            'Centang persetujuan pemrosesan data keuangan (wajib) dulu ya.';
      });
      return;
    }

    try {
      final result = await ref.read(bussnAppProvider.notifier).register(
            name: _nameController.text,
            email: _emailController.text,
            password: _passwordController.text,
            aiConsent: _consentAiOptional,
          );
      if (!mounted) return;

      if (!result.success) {
        setState(() {
          _formError = result.errorMessage ??
              'Lengkapi nama, email yang benar, dan kata sandi minimal 8 karakter.';
        });
        return;
      }

      setState(() => _formError = null);
      context.go('/setup');
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _formError = 'Gagal terhubung ke server. Periksa koneksi dan coba lagi.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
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
                    const AuthFloralHeader(
                      title: 'Buat akun baru',
                      subtitle: 'Mulai kenali kondisi keuangan usahamu.',
                      showBack: true,
                    ),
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
                            Text(
                              'Nama Lengkap',
                              style: BussnTypography.body14Medium,
                            ),
                            const SizedBox(height: BussnSpacing.sm),
                            TextFormField(
                              controller: _nameController,
                              textInputAction: TextInputAction.next,
                              style: BussnTypography.body14Medium,
                              decoration: const InputDecoration(
                                hintText: 'Nama pemilik usaha',
                              ),
                            ),

                            const SizedBox(height: BussnSpacing.lg),

                            Text('Email', style: BussnTypography.body14Medium),
                            const SizedBox(height: BussnSpacing.sm),
                            TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              style: BussnTypography.body14Medium,
                              decoration: const InputDecoration(
                                hintText: 'nama@gmail.com',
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
                              obscureText: _obscurePassword,
                              textInputAction: TextInputAction.done,
                              style: BussnTypography.body14Medium,
                              decoration: InputDecoration(
                                hintText: 'Minimal 8 karakter',
                                helperText: 'Gunakan minimal 8 karakter.',
                                suffixIcon: BussnPressable(
                                  onTap: () => setState(
                                    () => _obscurePassword = !_obscurePassword,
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

                            const SizedBox(height: BussnSpacing.lg),

                            Text(
                              'Persetujuan privasi data',
                              style: BussnTypography.title16,
                            ),
                            const SizedBox(height: BussnSpacing.xs),
                            Text(
                              'Dua persetujuan ini dipisah agar kamu bisa memilih dengan tenang.',
                              style: BussnTypography.caption12,
                            ),
                            const SizedBox(height: BussnSpacing.md),

                            // Persetujuan 1 (Wajib - UU PDP)
                            _ConsentTile(
                              checked: _consentCoreData,
                              badgeText: 'Wajib',
                              badgeBg: BussnColors.primarySoft,
                              badgeFg: BussnColors.textPrimary,
                              title: 'Pemrosesan data keuangan usaha',
                              description:
                                  'Saya menyetujui BussnApp memproses catatan transaksi untuk menyusun laporan dan skor kesiapan usaha.',
                              onChanged: (val) => setState(() {
                                _consentCoreData = val;
                                if (val) _formError = null;
                              }),
                            ),

                            const SizedBox(height: BussnSpacing.md),

                            // Persetujuan 2 (Opsional - AI)
                            _ConsentTile(
                              checked: _consentAiOptional,
                              badgeText: 'Opsional',
                              badgeBg: BussnColors.surfaceInput,
                              badgeFg: BussnColors.textMuted,
                              title: 'Ringkasan data untuk saran AI',
                              description:
                                  'Saya mengizinkan ringkasan data usaha dikirim ke penyedia AI untuk saran dan langkah perbaikan. Tanpa ini, laporan dan skor tetap berjalan.',
                              onChanged: (val) => setState(
                                () => _consentAiOptional = val,
                              ),
                            ),

                            if (_formError != null) ...[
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
                                      _formError!,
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
                              label: 'Daftar sekarang',
                              onPressed: _consentCoreData ? _onRegister : null,
                            ),

                            if (!_consentCoreData) ...[
                              const SizedBox(height: BussnSpacing.sm),
                              Text(
                                'Centang persetujuan pertama (Wajib) agar tombol Daftar aktif.',
                                textAlign: TextAlign.center,
                                style: BussnTypography.caption12,
                              ),
                            ],

                            const SizedBox(height: BussnSpacing.md),

                            Center(
                              child: BussnPressable(
                                onTap: () => context.go('/login'),
                                semanticLabel: 'Sudah punya akun? Masuk',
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
                                          'Sudah punya akun?',
                                          style: BussnTypography.body14,
                                        ),
                                        Text(
                                          'Masuk',
                                          style: BussnTypography.body14Medium
                                              .copyWith(
                                                color:
                                                    BussnColors.textAccentLink,
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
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

class _ConsentTile extends StatelessWidget {
  const _ConsentTile({
    required this.checked,
    required this.badgeText,
    required this.badgeBg,
    required this.badgeFg,
    required this.title,
    required this.description,
    required this.onChanged,
  });

  final bool checked;
  final String badgeText;
  final Color badgeBg;
  final Color badgeFg;
  final String title;
  final String description;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BussnRadius.inputAll,
      onTap: () {
        BussnMotion.lightHaptic();
        onChanged(!checked);
      },
      child: Padding(
        padding: const EdgeInsets.only(bottom: 3),
        child: AnimatedContainer(
          duration: BussnMotion.duration(context, BussnMotion.pressDuration),
          constraints: const BoxConstraints(minHeight: BussnSpacing.touchMin),
          padding: const EdgeInsets.all(BussnSpacing.md),
          decoration: BoxDecoration(
            color: checked ? BussnColors.surface : BussnColors.surfaceCard,
            borderRadius: BussnRadius.tileAll,
            border: Border.all(
              color: checked ? BussnColors.primaryPressed : BussnColors.border,
              width: checked ? 1.6 : 1.0,
            ),
            boxShadow: checked
                ? BussnShadows.keycap(BussnColors.creamLip, pressed: true)
                : const [],
          ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 24,
              height: 24,
              child: Checkbox(
                value: checked,
                onChanged: (v) => onChanged(v ?? false),
                activeColor: BussnColors.primary,
                checkColor: BussnColors.textPrimary,
                side: const BorderSide(
                  color: BussnColors.borderStrong,
                  width: 1.5,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ),
            const SizedBox(width: BussnSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: BussnSpacing.sm,
                    runSpacing: BussnSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(title, style: BussnTypography.body14Medium),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: BussnSpacing.sm,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BussnRadius.pillAll,
                        ),
                        child: Text(
                          badgeText,
                          style: BussnTypography.caption12.copyWith(
                            color: badgeFg,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: BussnSpacing.xs),
                  Text(
                    description,
                    style: BussnTypography.caption12.copyWith(fontSize: 12.5),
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

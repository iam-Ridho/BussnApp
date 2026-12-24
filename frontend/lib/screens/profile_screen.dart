import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../domain/models/app_models.dart';
import '../state/app_providers.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';
import '../widgets/bussn_background.dart';
import '../widgets/bussn_bottom_nav.dart';
import '../widgets/bussn_button.dart';
import '../widgets/bussn_chip.dart';

/// Layar Profil Usaha & Pengaturan terhubung ke AuthProfileRepository via Riverpod.
/// Memuat label "Mode demo", pemilih 3 skenario skor, tombol "Reset data demo",
/// saklar Izin Analisis AI (menyembunyikan fitur AI saat mati), Kurangi Animasi,
/// Ekspor Data, spanduk offline, Keluar, dan Hapus Akun.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: BussnColors.darkAction,
          shape: RoundedRectangleBorder(borderRadius: BussnRadius.inputAll),
          content: Text(
            msg,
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
        }
      },
    );
  }

  Future<void> _confirmResetDemo() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: BussnColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BussnRadius.cardAll),
        title: Text('Reset data demo?', style: BussnTypography.title16),
        content: Text(
          'Semua transaksi tambahan, perubahan produk, stok, dan status Action Plan akan dikembalikan ke data demo awal.',
          style: BussnTypography.body14.copyWith(color: BussnColors.textMuted),
        ),
        actions: [
          BussnButton(
            label: 'Batalkan',
            variant: BussnButtonVariant.secondaryCream,
            onPressed: () => Navigator.of(dialogCtx).pop(false),
          ),
          const SizedBox(height: BussnSpacing.sm),
          BussnButton(
            label: 'Ya, reset data demo',
            onPressed: () => Navigator.of(dialogCtx).pop(true),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await ref.read(bussnAppProvider.notifier).resetDemoData();
    if (!mounted) return;
    MotionPreferences.maybeOf(context)?.value = false;
    _showSnack('Data demo berhasil dikembalikan ke awal.');
  }

  Future<void> _confirmDeleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: BussnColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BussnRadius.cardAll),
        title: Text(
          'Hapus akun ini?',
          style: BussnTypography.title16,
        ),
        content: Text(
          'Seluruh catatan transaksi, struk, produk, dan pengaturan lokal di mode demo akan dihapus dan kamu akan keluar ke layar Masuk.',
          style: BussnTypography.body14.copyWith(
            color: BussnColors.textMuted,
          ),
        ),
        actions: [
          BussnButton(
            label: 'Batalkan',
            variant: BussnButtonVariant.secondaryCream,
            onPressed: () => Navigator.of(dialogCtx).pop(false),
          ),
          const SizedBox(height: BussnSpacing.sm),
          BussnButton(
            label: 'Tetap hapus',
            variant: BussnButtonVariant.secondaryDark,
            onPressed: () => Navigator.of(dialogCtx).pop(true),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await ref.read(bussnAppProvider.notifier).deleteAccount();
    if (!mounted) return;
    context.go('/login');
  }

  Future<void> _logout() async {
    await ref.read(bussnAppProvider.notifier).logout();
    if (!mounted) return;
    context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final appState = ref.watch(bussnAppProvider);
    final auth = appState.auth;
    final profile = appState.profile;
    final prefs = appState.preferences;
    final motionNotifier = MotionPreferences.maybeOf(context);
    final reducedMotion = prefs.reduceMotion || (motionNotifier?.value ?? false);

    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        title: const Text('Profil'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: BussnSpacing.md),
            child: Center(
              child: BussnChip(
                label: prefs.offlinePreview ? 'Offline aktif' : 'Cek offline',
                icon: prefs.offlinePreview
                    ? Icons.wifi_off_rounded
                    : Icons.wifi_rounded,
                selected: prefs.offlinePreview,
                onTap: () => ref
                    .read(bussnAppProvider.notifier)
                    .setOfflinePreview(!prefs.offlinePreview),
              ),
            ),
          ),
        ],
      ),
      body: BussnWarmCanvas(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            BussnSpacing.page,
            BussnSpacing.md,
            BussnSpacing.page,
            118,
          ),
          children: [
            // Label Mode demo (wajib kriteria TASK_5.md)
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: BussnSpacing.md,
                  vertical: BussnSpacing.xs + 2,
                ),
                decoration: BoxDecoration(
                  color: BussnColors.surfaceInput,
                  borderRadius: BussnRadius.pillAll,
                  border: Border.all(color: BussnColors.primaryPressed),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.science_outlined,
                      size: 16,
                      color: BussnColors.yellowFieldText,
                    ),
                    const SizedBox(width: BussnSpacing.xs),
                    Flexible(
                      child: Text(
                        'Mode demo • data tersimpan lokal di perangkatmu',
                        style: BussnTypography.caption12.copyWith(
                          color: BussnColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: BussnSpacing.md),

            // Spanduk Offline
            if (prefs.offlinePreview) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(BussnSpacing.md),
                decoration: BoxDecoration(
                  color: BussnColors.scoreOrangeBg,
                  borderRadius: BussnRadius.inputAll,
                  border: Border.all(color: BussnColors.scoreOrange),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 1),
                      child: Icon(
                        Icons.wifi_off_rounded,
                        size: 20,
                        color: BussnColors.scoreOrangeText,
                      ),
                    ),
                    const SizedBox(width: BussnSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Kamu sedang offline',
                            style: BussnTypography.body14Medium.copyWith(
                              color: BussnColors.scoreOrangeText,
                            ),
                          ),
                          Text(
                            'Catatan tetap bisa dilihat dan disimpan lokal. Sinkronisasi lanjut otomatis saat koneksi kembali.',
                            style: BussnTypography.caption12.copyWith(
                              color: BussnColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: BussnSpacing.lg),
            ],

            // Header avatar & nama usaha (mengacu 201715.png)
            BussnStaggeredEnter(
              index: 0,
              child: Column(
                children: [
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      color: BussnColors.primarySoft,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: BussnColors.textPrimary,
                        width: 2,
                      ),
                    ),
                    child: const Icon(
                      Icons.storefront_rounded,
                      size: 48,
                      color: BussnColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: BussnSpacing.md),
                  Text(
                    profile.businessName,
                    style: BussnTypography.h2_24,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${auth.name} • ${profile.handle}',
                    style: BussnTypography.body14.copyWith(
                      color: BussnColors.textMuted,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: BussnSpacing.md),
                  BussnButton(
                    label: 'Edit Profil Usaha',
                    leadingIcon: Icons.edit_outlined,
                    onPressed: () => context.push('/setup?mode=edit'),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: BussnSpacing.lg),
              child: Divider(color: BussnColors.borderStrong),
            ),

            // Kartu Ringkasan Usaha amber organik persis 201715.png
            BussnStaggeredEnter(
              index: 1,
              child: OrganicAmberCard(
                padding: const EdgeInsets.all(BussnSpacing.lg),
                child: Column(
                  children: [
                    _ProfileAmberRow(
                      icon: Icons.storefront_outlined,
                      label: 'Jenis Usaha',
                      value: profile.category,
                    ),
                    const _AmberDivider(),
                    _ProfileAmberRow(
                      icon: Icons.calendar_today_outlined,
                      label: 'Lama Berjalan',
                      value: profile.duration,
                    ),
                    const _AmberDivider(),
                    _ProfileAmberRow(
                      icon: Icons.payments_outlined,
                      label: 'Omzet per bulan',
                      value: profile.monthlyRevenueLabel,
                    ),
                    const _AmberDivider(),
                    _ProfileAmberRow(
                      icon: Icons.receipt_long_outlined,
                      label: 'Pencatatan keuangan',
                      value: profile.separationStatus,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: BussnSpacing.xl),

            // Pemilih 3 Skenario Demo (Hari pertama / Minggu 3 / Bulan 3) — TASK_5.md
            Text('Skenario Skor Demo', style: BussnTypography.title16),
            const SizedBox(height: BussnSpacing.xs),
            Text(
              'Ganti skenario untuk melihat perubahan skor, 7 indikator, masalah, dan status Growth Plan.',
              style: BussnTypography.caption12,
            ),
            const SizedBox(height: BussnSpacing.md),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(BussnSpacing.md),
              decoration: BoxDecoration(
                color: BussnColors.surfaceCard,
                borderRadius: BussnRadius.cardAll,
                border: Border.all(color: BussnColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: BussnSpacing.sm,
                    runSpacing: BussnSpacing.xs,
                    children: [
                      for (final sc in DemoScenario.values)
                        BussnChip(
                          label: sc.label,
                          selected: prefs.scenario == sc,
                          onTap: () async {
                            await ref
                                .read(bussnAppProvider.notifier)
                                .setScenario(sc);
                            _showSnack(
                              'Skenario diubah ke "${sc.label}" (${sc.subtitle}).',
                            );
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: BussnSpacing.sm),
                  Text(
                    'Aktif: ${prefs.scenario.label} — ${prefs.scenario.subtitle}',
                    style: BussnTypography.caption12.copyWith(
                      color: BussnColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: BussnSpacing.xl),

            // Pengaturan, Izin AI, Ekspor, dan Aksesibilitas
            Text('Pengaturan & Privasi', style: BussnTypography.title16),
            const SizedBox(height: BussnSpacing.md),
            Material(
              color: BussnColors.surfaceCard,
              shape: RoundedRectangleBorder(
                borderRadius: BussnRadius.cardAll,
                side: const BorderSide(color: BussnColors.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  SwitchListTile(
                    value: prefs.aiConsentEnabled,
                    activeThumbColor: BussnColors.textPrimary,
                    activeTrackColor: BussnColors.primary,
                    title: Text(
                      'Izin Analisis AI',
                      style: BussnTypography.body14Medium,
                    ),
                    subtitle: Text(
                      prefs.aiConsentEnabled
                          ? 'Izinkan asisten AI membaca ringkasan catatan untuk memberi saran.'
                          : 'Izin AI dimatikan — fitur Konsultasi AI disembunyikan.',
                      style: BussnTypography.caption12,
                    ),
                    onChanged: (v) async {
                      await ref
                          .read(bussnAppProvider.notifier)
                          .setAiConsent(v);
                      _showSnack(
                        v
                            ? 'Izin analisis AI diaktifkan.'
                            : 'Izin analisis AI dimatikan. Fitur AI disembunyikan.',
                      );
                    },
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    value: reducedMotion,
                    activeThumbColor: BussnColors.textPrimary,
                    activeTrackColor: BussnColors.primary,
                    title: Text(
                      'Kurangi Animasi',
                      style: BussnTypography.body14Medium,
                    ),
                    subtitle: Text(
                      'Tampilan langsung ke keadaan akhir tanpa transisi bergerak.',
                      style: BussnTypography.caption12,
                    ),
                    onChanged: (v) async {
                      motionNotifier?.value = v;
                      await ref
                          .read(bussnAppProvider.notifier)
                          .setReduceMotion(v);
                      _showSnack(
                        v
                            ? 'Mode kurangi animasi aktif.'
                            : 'Animasi standar aktif kembali.',
                      );
                    },
                  ),
                  if (prefs.aiConsentEnabled) ...[
                    const Divider(height: 1),
                    _ProfileMenuTile(
                      icon: Icons.smart_toy_outlined,
                      title: 'Konsultasi AI',
                      subtitle: 'Tanya soal skor, margin, atau rencana cabang',
                      onTap: () => context.push('/chat'),
                    ),
                  ],
                  const Divider(height: 1),
                  _ProfileMenuTile(
                    icon: Icons.download_outlined,
                    title: 'Ekspor Data Usaha',
                    subtitle: 'Pratinjau laporan PDF atau salinan catatan',
                    onTap: () => context.push('/laporan/pdf'),
                  ),
                  const Divider(height: 1),
                  _ProfileMenuTile(
                    icon: Icons.widgets_outlined,
                    title: 'Galeri Komponen',
                    subtitle: 'Lihat fondasi desain dan status komponen',
                    onTap: () => context.push('/galeri'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: BussnSpacing.xl),

            // Tombol Reset data demo (wajib TASK_5.md)
            BussnButton(
              label: 'Reset data demo',
              variant: BussnButtonVariant.outline,
              leadingIcon: Icons.restart_alt_rounded,
              onPressed: _confirmResetDemo,
            ),
            const SizedBox(height: BussnSpacing.sm),
            BussnButton(
              label: 'Keluar dari Akun',
              variant: BussnButtonVariant.secondaryCream,
              leadingIcon: Icons.logout_rounded,
              onPressed: _logout,
            ),
            const SizedBox(height: BussnSpacing.sm),
            BussnButton(
              label: 'Hapus Akun',
              variant: BussnButtonVariant.secondaryDark,
              leadingIcon: Icons.delete_outline_rounded,
              onPressed: _confirmDeleteAccount,
            ),
          ],
        ),
      ),
      bottomNavigationBar: BussnBottomNav(
        selectedIndex: 4,
        onSelectTab: (idx) {
          switch (idx) {
            case 0:
              context.go('/beranda');
            case 1:
              context.go('/laporan');
            case 3:
              context.go('/diagnosis');
            case 4:
              break;
          }
        },
        onTapCatat: _openCatatSheet,
      ),
    );
  }
}

class _ProfileAmberRow extends StatelessWidget {
  const _ProfileAmberRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: BussnColors.surface,
            borderRadius: BussnRadius.chipAll,
          ),
          child: Icon(icon, size: 20, color: BussnColors.textPrimary),
        ),
        const SizedBox(width: BussnSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: BussnTypography.caption12.copyWith(
                  color: BussnColors.textPrimary,
                ),
              ),
              Text(
                value,
                style: BussnTypography.body14Medium.copyWith(
                  fontWeight: FontWeight.w700,
                  color: BussnColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AmberDivider extends StatelessWidget {
  const _AmberDivider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: BussnSpacing.md),
      child: Divider(
        height: 1,
        color: BussnColors.textPrimary.withValues(alpha: 0.16),
      ),
    );
  }
}

class _ProfileMenuTile extends StatelessWidget {
  const _ProfileMenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: BussnSpacing.lg,
        vertical: BussnSpacing.xs,
      ),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: BussnColors.primarySoft,
          borderRadius: BussnRadius.chipAll,
        ),
        child: Icon(icon, size: 20, color: BussnColors.textPrimary),
      ),
      title: Text(title, style: BussnTypography.body14Medium),
      subtitle: Text(subtitle, style: BussnTypography.caption12),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: BussnColors.textPrimary,
      ),
      onTap: onTap,
    );
  }
}

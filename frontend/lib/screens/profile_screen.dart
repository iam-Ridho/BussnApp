import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../data/remote/api_client.dart';
import '../domain/models/app_models.dart';
import '../state/app_providers.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';
import '../widgets/bussn_background.dart';
import '../widgets/bussn_bottom_nav.dart';
import '../widgets/bussn_button.dart';
import '../widgets/bussn_chip.dart';
import '../widgets/bussn_illustration.dart';
import '../widgets/hairline_group.dart';

/// Layar Profil Usaha & Pengaturan (tetap ListView) meniru 201715.png:
/// avatar bulat 112 dp (avatar_said) cincin tinta 3 px, nama w800, handle konsisten,
/// tombol Edit keycap emas, pembatas tinta 1 px, 1 OrganicAmberCard 4 baris ber-art 3D,
/// serta pengaturan dalam HairlineGroup.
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
        title: Text('Hapus akun ini?', style: BussnTypography.title16),
        content: Text(
          'Seluruh catatan transaksi, struk, produk, dan pengaturan lokal di mode demo akan dihapus dan kamu akan keluar ke layar Masuk.',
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
        rays: BussnRays.topLeft,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            BussnSpacing.page,
            BussnSpacing.sm,
            BussnSpacing.page,
            118,
          ),
          children: [
            if (useDemoMode) ...[
              // Label Mode demo (wajib kriteria TASK_5.md)
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: BussnSpacing.md,
                    vertical: BussnSpacing.xs + 2,
                  ),
                  decoration: BoxDecoration(
                    color: BussnColors.surface,
                    borderRadius: BussnRadius.pillAll,
                    border: Border.all(color: BussnColors.border),
                    boxShadow: BussnShadows.tile,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.science_outlined,
                        size: 15,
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
            ],

            // Spanduk Offline rapi
            if (prefs.offlinePreview) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(BussnSpacing.md),
                decoration: BoxDecoration(
                  color: BussnColors.scoreOrangeBg,
                  borderRadius: BussnRadius.tileAll,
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
                              fontWeight: FontWeight.w800,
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

            // Header avatar bulat 112 dp cincin tinta 3 px + nama w800 + handle konsisten (persis 201715.png)
            BussnStaggeredEnter(
              index: 0,
              child: Column(
                children: [
                  Container(
                    width: 112,
                    height: 112,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: BussnColors.primarySoft,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: BussnColors.textPrimary,
                        width: 3,
                      ),
                      boxShadow: BussnShadows.soft,
                    ),
                    child: const ClipOval(
                      child: ColoredBox(
                        color: Color(0xFF263352),
                        child: BussnIllustration(
                          art: BussnArt.avatarSaid,
                          size: 104,
                          fit: BoxFit.cover,
                        ),
                      ),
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
                      fontWeight: FontWeight.w500,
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

            // Garis pembatas tinta 1 px persis 201715.png
            Padding(
              padding: const EdgeInsets.symmetric(vertical: BussnSpacing.lg),
              child: Container(
                height: 1.2,
                color: BussnColors.textPrimary.withValues(alpha: 0.72),
              ),
            ),

            // 1 OrganicAmberCard 4 baris ber-art 3D clay (persis 201715.png!)
            BussnStaggeredEnter(
              index: 1,
              child: OrganicAmberCard(
                padding: const EdgeInsets.all(BussnSpacing.lg + 2),
                child: Column(
                  children: [
                    OrganicAmberRow(
                      art: BussnArt.store,
                      label: 'Jenis Usaha',
                      value: profile.category,
                    ),
                    OrganicAmberRow(
                      art: BussnArt.calendar,
                      label: 'Lama Berjalan',
                      value: profile.duration,
                      showDivider: true,
                    ),
                    OrganicAmberRow(
                      art: BussnArt.coin,
                      label: 'Omzet per bulan',
                      value: profile.monthlyRevenueLabel,
                      showDivider: true,
                    ),
                    OrganicAmberRow(
                      art: BussnArt.ledgerBook,
                      label: 'Pencatatan keuangan',
                      value: profile.separationStatus,
                      showDivider: true,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: BussnSpacing.xl),

            if (useDemoMode) ...[
              // Pemilih 3 Skenario Demo (Hari pertama / Minggu 3 / Bulan 3)
              Text('Skenario Skor Demo', style: BussnTypography.title16),
              const SizedBox(height: 2),
              Text(
                'Ganti skenario untuk melihat perubahan skor, 7 indikator, masalah, dan status Growth Plan.',
                style: BussnTypography.caption12,
              ),
              const SizedBox(height: BussnSpacing.md),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(BussnSpacing.lg),
                decoration: BoxDecoration(
                  color: BussnColors.surface,
                  borderRadius: BussnRadius.cardAll,
                  boxShadow: BussnShadows.soft,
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
            ],

            // Pengaturan, Izin AI, Ekspor, dan Aksesibilitas dalam HairlineGroup
            Text('Pengaturan & Privasi', style: BussnTypography.title16),
            const SizedBox(height: BussnSpacing.md),
            HairlineGroup(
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
                    await ref.read(bussnAppProvider.notifier).setAiConsent(v);
                    _showSnack(
                      v
                          ? 'Izin analisis AI diaktifkan.'
                          : 'Izin analisis AI dimatikan. Fitur AI disembunyikan.',
                    );
                  },
                ),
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
                if (prefs.aiConsentEnabled)
                  _ProfileMenuTile(
                    icon: Icons.smart_toy_outlined,
                    title: 'Konsultasi AI',
                    subtitle: 'Tanya soal skor, margin, atau rencana cabang',
                    onTap: () => context.push('/chat'),
                  ),
                _ProfileMenuTile(
                  icon: Icons.download_outlined,
                  title: 'Ekspor Data Usaha',
                  subtitle: 'Pratinjau laporan PDF atau salinan catatan',
                  onTap: () => context.push('/laporan/pdf'),
                ),
                if (useDemoMode)
                  _ProfileMenuTile(
                    icon: Icons.widgets_outlined,
                    title: 'Galeri Komponen',
                    subtitle: 'Lihat fondasi desain dan status komponen',
                    onTap: () => context.push('/galeri'),
                  ),
              ],
            ),
            const SizedBox(height: BussnSpacing.lg),

            // Grup aksi akun dalam HairlineGroup (Hapus Akun teks merah tegas)
            HairlineGroup(
              children: [
                if (useDemoMode)
                  _ProfileMenuTile(
                    icon: Icons.restart_alt_rounded,
                    title: 'Reset data demo',
                    subtitle: 'Kembalikan seluruh catatan ke kondisi awal demo',
                    onTap: _confirmResetDemo,
                  ),
                _ProfileMenuTile(
                  icon: Icons.logout_rounded,
                  title: 'Keluar dari Akun',
                  subtitle: 'Kembali ke layar Masuk BussnApp',
                  onTap: _logout,
                ),
                _ProfileMenuTile(
                  icon: Icons.delete_outline_rounded,
                  title: 'Hapus Akun',
                  subtitle: useDemoMode
                      ? 'Hapus seluruh data lokal demo di perangkat ini'
                      : 'Hapus akun dan seluruh data usahamu secara permanen',
                  danger: true,
                  onTap: _confirmDeleteAccount,
                ),
              ],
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

class _ProfileMenuTile extends StatelessWidget {
  const _ProfileMenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final fg = danger ? BussnColors.scoreRedText : BussnColors.textPrimary;
    final badgeBg = danger ? BussnColors.scoreRedBg : BussnColors.primarySoft;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: BussnSpacing.lg,
        vertical: BussnSpacing.xs,
      ),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: badgeBg,
          borderRadius: BussnRadius.chipAll,
        ),
        child: Icon(icon, size: 20, color: fg),
      ),
      title: Text(
        title,
        style: BussnTypography.body14Medium.copyWith(
          color: fg,
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Text(subtitle, style: BussnTypography.caption12),
      trailing: Icon(Icons.chevron_right_rounded, color: fg),
      onTap: onTap,
    );
  }
}

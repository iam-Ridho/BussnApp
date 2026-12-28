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
import '../widgets/bussn_button.dart';
import '../widgets/bussn_chip.dart';
import '../widgets/bussn_illustration.dart';
import '../widgets/money_field.dart';

/// Alur Profil Usaha & Setup Awal 5 langkah bertahap dengan progress bar kapsul.
/// Langkah 1 meniru komposisi "semanggi" 201602.png + ilustrasi 3D clay per langkah.
/// Tetap memakai SingleChildScrollView agar 100% kompatibel dengan test Task 5.
class SetupScreen extends ConsumerStatefulWidget {
  const SetupScreen({
    super.key,
    this.initialStep = 0,
    this.isEditMode = false,
  });

  final int initialStep;
  final bool isEditMode;

  @override
  ConsumerState<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends ConsumerState<SetupScreen> {
  static const int _totalSteps = 5;

  late int _step;
  late String _selectedCategory;
  late String _selectedDuration;
  late String _selectedEmployees;
  late String _selectedNib;
  late String _selectedSeparation;
  late bool _noDebt;
  String? _businessNameError;

  late final TextEditingController _businessNameCtrl;
  late final TextEditingController _cashCtrl;
  late final TextEditingController _capitalCtrl;
  late final TextEditingController _assetCtrl;
  late final TextEditingController _lenderCtrl;
  late final TextEditingController _debtCtrl;
  late final TextEditingController _installmentCtrl;
  late final TextEditingController _stockCtrl;

  @override
  void initState() {
    super.initState();
    _step = widget.initialStep.clamp(0, _totalSteps - 1);
    final appState = ref.read(bussnAppProvider);
    final profile = appState.profile;
    _selectedCategory = profile.category;
    _selectedDuration = profile.duration;
    _selectedEmployees = profile.employeeCount;
    _selectedNib = profile.nibStatus;
    _selectedSeparation = profile.separationStatus;
    _noDebt = !profile.hasDebt;

    final isFreshRealSetup = !useDemoMode &&
        !widget.isEditMode &&
        !appState.auth.hasCompletedSetup;
    _businessNameCtrl = TextEditingController(
      text: isFreshRealSetup ? '' : profile.businessName,
    );
    _cashCtrl = TextEditingController(
      text: isFreshRealSetup
          ? ''
          : formatRupiah(profile.initialCash, withPrefix: false),
    );
    _capitalCtrl = TextEditingController(
      text: isFreshRealSetup
          ? ''
          : formatRupiah(profile.initialCapital, withPrefix: false),
    );
    _assetCtrl = TextEditingController(
      text: isFreshRealSetup
          ? ''
          : formatRupiah(profile.initialAsset, withPrefix: false),
    );
    _lenderCtrl = TextEditingController(
      text: isFreshRealSetup ? '' : profile.lenderName,
    );
    _debtCtrl = TextEditingController(
      text: isFreshRealSetup
          ? ''
          : formatRupiah(profile.initialDebt, withPrefix: false),
    );
    _installmentCtrl = TextEditingController(
      text: isFreshRealSetup
          ? ''
          : formatRupiah(profile.monthlyInstallment, withPrefix: false),
    );
    _stockCtrl = TextEditingController(
      text: isFreshRealSetup
          ? ''
          : formatRupiah(profile.initialStockValue, withPrefix: false),
    );
  }

  @override
  void dispose() {
    _businessNameCtrl.dispose();
    _cashCtrl.dispose();
    _capitalCtrl.dispose();
    _assetCtrl.dispose();
    _lenderCtrl.dispose();
    _debtCtrl.dispose();
    _installmentCtrl.dispose();
    _stockCtrl.dispose();
    super.dispose();
  }

  BusinessProfileData _buildProfilePayload() {
    final current = ref.read(bussnAppProvider).profile;
    final cleanName = _businessNameCtrl.text.trim().isEmpty
        ? current.businessName
        : _businessNameCtrl.text.trim();
    final handleSlug = cleanName
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]'), '');
    return current.copyWith(
      businessName: cleanName,
      handle: handleSlug.isEmpty ? current.handle : '@$handleSlug',
      category: _selectedCategory,
      duration: _selectedDuration,
      employeeCount: _selectedEmployees,
      nibStatus: _selectedNib,
      separationStatus: _selectedSeparation,
      initialCash: parseRupiah(_cashCtrl.text),
      initialCapital: parseRupiah(_capitalCtrl.text),
      initialAsset: parseRupiah(_assetCtrl.text),
      hasDebt: !_noDebt,
      lenderName: _lenderCtrl.text.trim(),
      initialDebt: _noDebt ? 0 : parseRupiah(_debtCtrl.text),
      monthlyInstallment: _noDebt ? 0 : parseRupiah(_installmentCtrl.text),
      initialStockValue: parseRupiah(_stockCtrl.text),
    );
  }

  Future<void> _nextStep() async {
    if (_step == 2 && _businessNameCtrl.text.trim().isEmpty) {
      setState(() => _businessNameError = 'Isi nama usahamu terlebih dulu ya.');
      return;
    }
    if (_step < _totalSteps - 1) {
      setState(() {
        _businessNameError = null;
        _step++;
      });
    } else {
      await ref
          .read(bussnAppProvider.notifier)
          .saveProfile(_buildProfilePayload());
      if (!mounted) return;
      if (widget.isEditMode) {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/profil');
        }
      } else {
        context.go('/beranda');
      }
    }
  }

  Future<void> _skipToDayOne() async {
    await ref
        .read(bussnAppProvider.notifier)
        .saveProfile(_buildProfilePayload());
    if (!mounted) return;
    context.go('/beranda?hari1=1');
  }

  void _prevStep() {
    if (_step > 0) {
      setState(() => _step--);
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduced = BussnMotion.isReduced(context);

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: BussnWarmCanvas(
        rays: BussnRays.topLeft,
        child: SafeArea(
          child: Column(
            children: [
              // Bar atas: panah kembali + 5 segmen progress bar kapsul (201602.png)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  BussnSpacing.sm,
                  BussnSpacing.sm,
                  BussnSpacing.page,
                  BussnSpacing.xs,
                ),
                child: Row(
                  children: [
                    BussnPressable(
                      onTap: _prevStep,
                      semanticLabel: 'Langkah sebelumnya',
                      child: const SizedBox(
                        width: BussnSpacing.touchMin,
                        height: BussnSpacing.touchMin,
                        child: Icon(
                          Icons.arrow_back_rounded,
                          color: BussnColors.primaryPressed,
                          size: 26,
                        ),
                      ),
                    ),
                    const SizedBox(width: BussnSpacing.xs),
                    Expanded(
                      child: Row(
                        children: [
                          for (int i = 0; i < _totalSteps; i++) ...[
                            if (i > 0) const SizedBox(width: 6),
                            Expanded(
                              child: AnimatedContainer(
                                duration: BussnMotion.duration(
                                  context,
                                  BussnMotion.pageTransitionDuration,
                                ),
                                height: 9,
                                decoration: BoxDecoration(
                                  color: i <= _step
                                      ? BussnColors.primary
                                      : BussnColors.surface,
                                  borderRadius: BussnRadius.pillAll,
                                  boxShadow: i <= _step
                                      ? const [
                                          BoxShadow(
                                            color: BussnColors.primaryLip,
                                            offset: Offset(0, 2),
                                            blurRadius: 0,
                                          ),
                                        ]
                                      : BussnShadows.tile,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (_step >= 3) ...[
                      const SizedBox(width: BussnSpacing.xs),
                      BussnPressable(
                        onTap: _skipToDayOne,
                        semanticLabel:
                            'Lewati setup awal dan lanjut ke Beranda',
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minHeight: BussnSpacing.touchMin,
                            minWidth: BussnSpacing.touchMin,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: BussnSpacing.sm,
                            ),
                            child: Center(
                              widthFactor: 1.0,
                              child: Text(
                                'Lewati',
                                style: BussnTypography.caption12.copyWith(
                                  color: BussnColors.textAccentLink,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Konten langkah aktif (tetap SingleChildScrollView)
              Expanded(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(
                    BussnSpacing.page,
                    BussnSpacing.md,
                    BussnSpacing.page,
                    BussnSpacing.lg,
                  ),
                  child: AnimatedSwitcher(
                    duration: reduced
                        ? Duration.zero
                        : BussnMotion.pageTransitionDuration,
                    transitionBuilder: (child, anim) {
                      if (reduced) return child;
                      return FadeTransition(opacity: anim, child: child);
                    },
                    child: KeyedSubtree(
                      key: ValueKey('setup_step_$_step'),
                      child: _buildStepBody(context),
                    ),
                  ),
                ),
              ),

              // Tombol bawah keycap + indikator langkah (1/5 .. 5/5)
              Container(
                padding: const EdgeInsets.fromLTRB(
                  BussnSpacing.page,
                  BussnSpacing.sm,
                  BussnSpacing.page,
                  BussnSpacing.md,
                ),
                decoration: const BoxDecoration(
                  color: BussnColors.bg,
                  border: Border(
                    top: BorderSide(color: BussnColors.hairline),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        if (_step > 0) ...[
                          Expanded(
                            flex: 2,
                            child: BussnButton(
                              label: 'Kembali',
                              variant: BussnButtonVariant.secondaryDark,
                              onPressed: _prevStep,
                            ),
                          ),
                          const SizedBox(width: BussnSpacing.md),
                        ],
                        Expanded(
                          flex: 3,
                          child: BussnButton(
                            label: _step == _totalSteps - 1
                                ? (widget.isEditMode
                                    ? 'Simpan Profil'
                                    : 'Buka Beranda')
                                : 'Lanjut',
                            trailingIcon: _step == _totalSteps - 1
                                ? Icons.check_rounded
                                : Icons.arrow_forward_rounded,
                            onPressed: _nextStep,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: BussnSpacing.xs),
                    Text(
                      '${_step + 1}/$_totalSteps',
                      style: BussnTypography.tabular(
                        BussnTypography.caption12.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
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

  Widget _buildStepBody(BuildContext context) {
    switch (_step) {
      case 0:
        return _buildStep1Category(context);
      case 1:
        return _buildStep2Duration();
      case 2:
        return _buildStep3ProfileDetails();
      case 3:
        return _buildStep4CashAndCapital();
      default:
        return _buildStep5DebtAndStock();
    }
  }

  /// Langkah 1 (1/5): Mengacu langsung pada Onboarding 1 (201602.png).
  Widget _buildStep1Category(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const BussnIllustration(
          art: BussnArt.store,
          size: 112,
          contactShadow: true,
        ),
        const SizedBox(height: BussnSpacing.md),
        Text('Kenali bisnis kamu', style: BussnTypography.h2_24),
        const SizedBox(height: BussnSpacing.xs),
        Text(
          'Kami akan membantu kamu memahami kondisi bisnis dan potensi pertumbuhannya.',
          style: BussnTypography.body14.copyWith(color: BussnColors.textMuted),
        ),
        const SizedBox(height: BussnSpacing.lg),
        Text('Jenis Usaha Kamu Apa?', style: BussnTypography.h3_20),
        const SizedBox(height: BussnSpacing.md),
        _CategoryClusterSelector(
          selected: _selectedCategory,
          onSelected: (cat) => setState(() => _selectedCategory = cat),
        ),
      ],
    );
  }

  /// Langkah 2 (2/5): Mengacu pada Onboarding 2 (210759.png) dengan art kalender 3D.
  Widget _buildStep2Duration() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const BussnIllustration(
          art: BussnArt.calendar,
          size: 96,
          contactShadow: true,
        ),
        const SizedBox(height: BussnSpacing.md),
        Text('Sudah Berapa Lama Berjalan?', style: BussnTypography.h2_24),
        const SizedBox(height: BussnSpacing.xs),
        Text(
          'Ini membantu kami memahami tahap perkembangan usahamu saat ini.',
          style: BussnTypography.body14.copyWith(color: BussnColors.textMuted),
        ),
        const SizedBox(height: BussnSpacing.lg),
        for (final option in BussnDummy.businessDurations) ...[
          _SandRadioCard(
            label: option,
            selected: _selectedDuration == option,
            onTap: () => setState(() => _selectedDuration = option),
          ),
          const SizedBox(height: BussnSpacing.md),
        ],
      ],
    );
  }

  /// Langkah 3 (3/5): Profil Usaha lengkap dengan art store 3D.
  Widget _buildStep3ProfileDetails() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const BussnIllustration(
          art: BussnArt.store,
          size: 84,
          contactShadow: true,
        ),
        const SizedBox(height: BussnSpacing.md),
        Text('Lengkapi profil usahamu', style: BussnTypography.h2_24),
        const SizedBox(height: BussnSpacing.xs),
        Text(
          'Data singkat ini membuat penilaian kondisi usahamu lebih relevan.',
          style: BussnTypography.body14.copyWith(color: BussnColors.textMuted),
        ),
        const SizedBox(height: BussnSpacing.lg),
        Text('Nama usaha', style: BussnTypography.body14Medium),
        const SizedBox(height: BussnSpacing.sm),
        TextFormField(
          controller: _businessNameCtrl,
          style: BussnTypography.body14Medium,
          onChanged: (_) {
            if (_businessNameError != null) {
              setState(() => _businessNameError = null);
            }
          },
          decoration: InputDecoration(
            hintText: 'Contoh: Kedai Minuman Said',
            errorText: _businessNameError,
          ),
        ),
        const SizedBox(height: BussnSpacing.lg),
        Text('Jumlah karyawan', style: BussnTypography.body14Medium),
        const SizedBox(height: BussnSpacing.sm),
        Wrap(
          spacing: BussnSpacing.sm,
          runSpacing: BussnSpacing.xs,
          children: [
            for (final count in BussnDummy.employeeCounts)
              BussnChip(
                label: count,
                selected: _selectedEmployees == count,
                onTap: () => setState(() => _selectedEmployees = count),
              ),
          ],
        ),
        const SizedBox(height: BussnSpacing.lg),
        Text(
          'Status NIB (Nomor Induk Berusaha)',
          style: BussnTypography.body14Medium,
        ),
        const SizedBox(height: BussnSpacing.sm),
        Wrap(
          spacing: BussnSpacing.sm,
          runSpacing: BussnSpacing.xs,
          children: [
            for (final nib in BussnDummy.nibStatuses)
              BussnChip(
                label: nib,
                selected: _selectedNib == nib,
                onTap: () => setState(() => _selectedNib = nib),
              ),
          ],
        ),
        const SizedBox(height: BussnSpacing.lg),
        Text(
          'Apakah rekening usaha terpisah?',
          style: BussnTypography.body14Medium,
        ),
        const SizedBox(height: BussnSpacing.sm),
        for (final opt in BussnDummy.separationOptions) ...[
          _SandRadioCard(
            label: opt,
            selected: _selectedSeparation == opt,
            onTap: () => setState(() => _selectedSeparation = opt),
          ),
          const SizedBox(height: BussnSpacing.sm),
        ],
      ],
    );
  }

  /// Langkah 4 (4/5): Setup Awal kas, modal, aset dengan art koin 3D.
  Widget _buildStep4CashAndCapital() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const BussnIllustration(
          art: BussnArt.coin,
          size: 84,
          contactShadow: true,
        ),
        const SizedBox(height: BussnSpacing.md),
        Text('Catat kas & modal awal', style: BussnTypography.h2_24),
        const SizedBox(height: BussnSpacing.xs),
        Text(
          'Cukup diisi sekali saja untuk menyusun gambaran awal neraca usahamu.',
          style: BussnTypography.body14.copyWith(color: BussnColors.textMuted),
        ),
        const SizedBox(height: BussnSpacing.lg),
        Container(
          padding: const EdgeInsets.all(BussnSpacing.lg),
          decoration: BoxDecoration(
            color: BussnColors.surfaceCard,
            borderRadius: BussnRadius.cardAll,
            boxShadow: BussnShadows.soft,
          ),
          child: Column(
            children: [
              MoneyField(
                label: 'Saldo kas awal usaha',
                controller: _cashCtrl,
                helperText: 'Uang tunai + saldo rekening khusus usaha saat ini.',
              ),
              const SizedBox(height: BussnSpacing.md),
              MoneyField(
                label: 'Modal awal usaha',
                controller: _capitalCtrl,
                helperText: 'Perkiraan modal yang sudah kamu tanamkan.',
              ),
              const SizedBox(height: BussnSpacing.md),
              MoneyField(
                label: 'Nilai aset & peralatan',
                controller: _assetCtrl,
                helperText: 'Contoh: mesin cup sealer, kulkas, gerobak.',
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Langkah 5 (5/5): Utang & stok awal dengan art kardus stok 3D.
  Widget _buildStep5DebtAndStock() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const BussnIllustration(
          art: BussnArt.boxes,
          size: 84,
          contactShadow: true,
        ),
        const SizedBox(height: BussnSpacing.md),
        Text('Utang usaha & stok awal', style: BussnTypography.h2_24),
        const SizedBox(height: BussnSpacing.xs),
        Text(
          'Terakhir, catat tanggungan usaha (jika ada) dan perkiraan stok bahanmu.',
          style: BussnTypography.body14.copyWith(color: BussnColors.textMuted),
        ),
        const SizedBox(height: BussnSpacing.lg),
        BussnPressable(
          onTap: () => setState(() => _noDebt = !_noDebt),
          semanticLabel: 'Tidak ada utang usaha',
          child: Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: AnimatedContainer(
              duration: BussnMotion.duration(context, BussnMotion.pressDuration),
              constraints: const BoxConstraints(minHeight: BussnSpacing.touchMin),
              padding: const EdgeInsets.symmetric(
                horizontal: BussnSpacing.lg,
                vertical: BussnSpacing.md,
              ),
              decoration: BoxDecoration(
                color: _noDebt
                    ? BussnColors.primarySoft
                    : BussnColors.surfaceInput,
                borderRadius: BussnRadius.inputAll,
                border: Border.all(
                  color: _noDebt
                      ? BussnColors.primaryPressed
                      : BussnColors.border,
                  width: _noDebt ? 1.6 : 1,
                ),
                boxShadow: BussnShadows.keycap(
                  _noDebt ? BussnColors.pastelLip : BussnColors.creamLip,
                  pressed: !_noDebt,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _noDebt
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: BussnColors.textPrimary,
                  ),
                  const SizedBox(width: BussnSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tidak ada utang usaha',
                          style: BussnTypography.body14Medium.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Matikan jika kamu punya cicilan bahan atau pinjaman usaha.',
                          style: BussnTypography.caption12,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (!_noDebt) ...[
          const SizedBox(height: BussnSpacing.md),
          Container(
            padding: const EdgeInsets.all(BussnSpacing.lg),
            decoration: BoxDecoration(
              color: BussnColors.surfaceCard,
              borderRadius: BussnRadius.cardAll,
              boxShadow: BussnShadows.soft,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Pemberi utang', style: BussnTypography.body14Medium),
                const SizedBox(height: BussnSpacing.sm),
                TextFormField(
                  controller: _lenderCtrl,
                  style: BussnTypography.body14Medium,
                  decoration: const InputDecoration(
                    hintText: 'Contoh: Koperasi / supplier bahan',
                  ),
                ),
                const SizedBox(height: BussnSpacing.md),
                MoneyField(
                  label: 'Sisa utang usaha',
                  controller: _debtCtrl,
                ),
                const SizedBox(height: BussnSpacing.md),
                MoneyField(
                  label: 'Cicilan per bulan',
                  controller: _installmentCtrl,
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: BussnSpacing.lg),
        Container(
          padding: const EdgeInsets.all(BussnSpacing.lg),
          decoration: BoxDecoration(
            color: BussnColors.surfaceCard,
            borderRadius: BussnRadius.cardAll,
            boxShadow: BussnShadows.soft,
          ),
          child: MoneyField(
            label: 'Perkiraan nilai stok bahan awal',
            controller: _stockCtrl,
            helperText: 'Total perkiraan bahan baku & barang dagangan saat ini.',
          ),
        ),
      ],
    );
  }
}

/// Selektor "semanggi" khas 201602.png: 4 tile keycap emas 2×2 dengan art 3D clay +
/// titik radio putih di pojok + lingkaran tengah "Lainnya" dengan koin 3D via Stack.
class _CategoryClusterSelector extends StatelessWidget {
  const _CategoryClusterSelector({
    required this.selected,
    required this.onSelected,
  });

  final String selected;
  final ValueChanged<String> onSelected;

  static const _items = [
    ('Makanan & Minuman', BussnArt.store),
    ('Retail', BussnArt.shoppingBag),
    ('Jasa', BussnArt.briefcase),
    ('Usaha Rumahan', BussnArt.homeStore),
    ('Lainnya', BussnArt.coin),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(1.0);
        final useCompactList = constraints.maxWidth < 305 || textScale > 1.18;

        if (useCompactList) {
          return Column(
            children: [
              for (final item in _items) ...[
                _SandRadioCard(
                  label: item.$1,
                  leadingArt: item.$2,
                  selected: selected == item.$1,
                  highlightGold: true,
                  onTap: () => onSelected(item.$1),
                ),
                const SizedBox(height: BussnSpacing.sm),
              ],
            ],
          );
        }

        final isCenterSelected = selected == _items[4].$1;

        return SizedBox(
          height: 274,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Column(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Expanded(
                          child: _GoldClusterTile(
                            label: _items[0].$1,
                            art: _items[0].$2,
                            selected: selected == _items[0].$1,
                            radioAlignment: Alignment.topLeft,
                            labelAlignment: Alignment.bottomLeft,
                            onTap: () => onSelected(_items[0].$1),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _GoldClusterTile(
                            label: _items[1].$1,
                            art: _items[1].$2,
                            selected: selected == _items[1].$1,
                            radioAlignment: Alignment.topRight,
                            labelAlignment: Alignment.bottomRight,
                            onTap: () => onSelected(_items[1].$1),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: Row(
                      children: [
                        Expanded(
                          child: _GoldClusterTile(
                            label: _items[2].$1,
                            art: _items[2].$2,
                            selected: selected == _items[2].$1,
                            radioAlignment: Alignment.bottomLeft,
                            labelAlignment: Alignment.topLeft,
                            onTap: () => onSelected(_items[2].$1),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _GoldClusterTile(
                            label: _items[3].$1,
                            art: _items[3].$2,
                            selected: selected == _items[3].$1,
                            radioAlignment: Alignment.bottomRight,
                            labelAlignment: Alignment.topRight,
                            onTap: () => onSelected(_items[3].$1),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              // Lingkaran tengah "Lainnya" dengan koin 3D + bingkai putih seperti 201602.png
              BussnPressable(
                onTap: () => onSelected(_items[4].$1),
                semanticLabel: 'Pilih jenis usaha ${_items[4].$1}',
                child: AnimatedScale(
                  scale: isCenterSelected && !BussnMotion.isReduced(context)
                      ? 1.03
                      : 1.0,
                  duration: BussnMotion.oneShot(context, 200),
                  curve: Curves.easeOutBack,
                  child: Container(
                    width: 108,
                    height: 108,
                    decoration: BoxDecoration(
                      gradient: BussnGradients.goldFace,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isCenterSelected
                            ? BussnColors.textPrimary
                            : BussnColors.bg,
                        width: isCenterSelected ? 3.2 : 5,
                      ),
                      boxShadow: BussnShadows.keycap(BussnColors.primaryLip),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        BussnIllustration(art: _items[4].$2, size: 44),
                        const SizedBox(height: 2),
                        Text(
                          _items[4].$1,
                          style: BussnTypography.body14Medium.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _GoldClusterTile extends StatelessWidget {
  const _GoldClusterTile({
    required this.label,
    required this.art,
    required this.selected,
    required this.radioAlignment,
    required this.labelAlignment,
    required this.onTap,
  });

  final String label;
  final BussnArt art;
  final bool selected;
  final Alignment radioAlignment;
  final Alignment labelAlignment;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isTop = radioAlignment.y < 0;
    final isLeft = radioAlignment.x < 0;
    final reduced = BussnMotion.isReduced(context);

    return BussnPressable(
      onTap: onTap,
      semanticLabel: 'Pilih jenis usaha $label',
      child: Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: AnimatedScale(
          scale: selected && !reduced ? 1.03 : 1.0,
          duration: BussnMotion.oneShot(context, 200),
          curve: Curves.easeOutBack,
          child: AnimatedContainer(
            duration: BussnMotion.duration(context, BussnMotion.pressDuration),
            padding: const EdgeInsets.all(BussnSpacing.md),
            decoration: BoxDecoration(
              gradient: selected
                  ? BussnGradients.amberFace
                  : BussnGradients.goldFace,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: selected
                    ? BussnColors.textPrimary
                    : BussnColors.surface.withValues(alpha: 0.35),
                width: selected ? 2.2 : 1.0,
              ),
              boxShadow: BussnShadows.keycap(
                selected ? BussnColors.amberLip : BussnColors.primaryLip,
              ),
            ),
            child: Stack(
              children: [
                // Bulatan radio putih di sudut luar (persis 201602.png)
                Align(
                  alignment: radioAlignment,
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: BussnColors.surface,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected
                            ? BussnColors.textPrimary
                            : BussnColors.borderStrong,
                        width: selected ? 2 : 1,
                      ),
                    ),
                    child: selected
                        ? const Icon(
                            Icons.check_rounded,
                            size: 15,
                            color: BussnColors.textPrimary,
                          )
                        : null,
                  ),
                ),
                // Ilustrasi 3D clay di sisi berlawanan radio
                Align(
                  alignment:
                      Alignment(-radioAlignment.x * 0.72, isTop ? -0.78 : 0.78),
                  child: BussnIllustration(art: art, size: 54),
                ),
                // Label kontras tinggi (#1F2430 pada #F5C242 = 9,37:1)
                Align(
                  alignment: labelAlignment,
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: isLeft ? 42 : 0,
                      left: !isLeft ? 42 : 0,
                    ),
                    child: Text(
                      label,
                      maxLines: 2,
                      textAlign: isLeft ? TextAlign.left : TextAlign.right,
                      style: BussnTypography.body14Medium.copyWith(
                        fontWeight: FontWeight.w800,
                        height: 1.16,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Kartu opsi pilihan radio krem keycap mengikuti Onboarding 2 (210759.png).
class _SandRadioCard extends StatelessWidget {
  const _SandRadioCard({
    required this.label,
    required this.selected,
    required this.onTap,
    this.leadingArt,
    this.highlightGold = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final BussnArt? leadingArt;
  final bool highlightGold;

  @override
  Widget build(BuildContext context) {
    final bgColor = selected
        ? (highlightGold ? BussnColors.primary : BussnColors.primarySoft)
        : BussnColors.surfaceCard;

    return BussnPressable(
      onTap: onTap,
      semanticLabel: label,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: AnimatedContainer(
          duration: BussnMotion.duration(context, BussnMotion.pressDuration),
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(
            horizontal: BussnSpacing.lg,
            vertical: BussnSpacing.md,
          ),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BussnRadius.tileAll,
            border: Border.all(
              color: selected ? BussnColors.textPrimary : BussnColors.border,
              width: selected ? 1.8 : 1.0,
            ),
            boxShadow: BussnShadows.keycap(
              selected ? BussnColors.pastelLip : BussnColors.creamLip,
              pressed: !selected,
            ),
          ),
          child: Row(
            children: [
              if (leadingArt != null) ...[
                BussnIllustration(art: leadingArt!, size: 36),
                const SizedBox(width: BussnSpacing.md),
              ],
              Expanded(
                child: Text(
                  label,
                  style: BussnTypography.body14Medium.copyWith(
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: BussnSpacing.sm),
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: BussnColors.surface,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected
                        ? BussnColors.textPrimary
                        : BussnColors.borderStrong,
                    width: selected ? 2 : 1.2,
                  ),
                ),
                child: selected
                    ? const Icon(
                        Icons.check_rounded,
                        size: 15,
                        color: BussnColors.textPrimary,
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

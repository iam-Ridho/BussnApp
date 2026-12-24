import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../data/dummy.dart';
import '../domain/models/app_models.dart';
import '../state/app_providers.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';
import '../widgets/bussn_background.dart';
import '../widgets/bussn_button.dart';
import '../widgets/bussn_chip.dart';
import '../widgets/money_field.dart';

/// Alur Profil Usaha & Setup Awal 5 langkah bertahap dengan progress bar kapsul.
/// Menyimpan profil usaha ke AuthProfileRepository lokal via Riverpod.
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
    final profile = ref.read(bussnAppProvider).profile;
    _selectedCategory = profile.category;
    _selectedDuration = profile.duration;
    _selectedEmployees = profile.employeeCount;
    _selectedNib = profile.nibStatus;
    _selectedSeparation = profile.separationStatus;
    _noDebt = !profile.hasDebt;

    _businessNameCtrl = TextEditingController(text: profile.businessName);
    _cashCtrl = TextEditingController(
      text: formatRupiah(profile.initialCash, withPrefix: false),
    );
    _capitalCtrl = TextEditingController(
      text: formatRupiah(profile.initialCapital, withPrefix: false),
    );
    _assetCtrl = TextEditingController(
      text: formatRupiah(profile.initialAsset, withPrefix: false),
    );
    _lenderCtrl = TextEditingController(text: profile.lenderName);
    _debtCtrl = TextEditingController(
      text: formatRupiah(profile.initialDebt, withPrefix: false),
    );
    _installmentCtrl = TextEditingController(
      text: formatRupiah(profile.monthlyInstallment, withPrefix: false),
    );
    _stockCtrl = TextEditingController(
      text: formatRupiah(profile.initialStockValue, withPrefix: false),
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
                                height: 8,
                                decoration: BoxDecoration(
                                  color: i <= _step
                                      ? BussnColors.primary
                                      : BussnColors.surface,
                                  borderRadius: BussnRadius.pillAll,
                                  border: Border.all(
                                    color: i <= _step
                                        ? BussnColors.primaryPressed
                                        : BussnColors.border,
                                  ),
                                  boxShadow: BussnShadows.tile,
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
                        semanticLabel: 'Lewati setup awal dan lanjut ke Beranda',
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

              // Konten langkah aktif (aman scroll saat keyboard muncul & skala 130%)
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

              // Tombol bawah + indikator langkah (1/5 .. 5/5)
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
                    top: BorderSide(color: BussnColors.border),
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
                    const SizedBox(height: BussnSpacing.sm),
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
        const SizedBox(
          height: 112,
          child: Align(
            alignment: Alignment.centerLeft,
            child: CustomPaint(
              size: Size(136, 108),
              painter: _ShopIllustrationPainter(),
            ),
          ),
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

  /// Langkah 2 (2/5): Mengacu langsung pada Onboarding 2 (210759.png).
  Widget _buildStep2Duration() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(
          height: 100,
          child: Align(
            alignment: Alignment.centerLeft,
            child: CustomPaint(
              size: Size(96, 92),
              painter: _CalendarIllustrationPainter(),
            ),
          ),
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

  /// Langkah 3 (3/5): Profil Usaha lengkap (PRD A-04).
  Widget _buildStep3ProfileDetails() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
        Text('Status NIB (Nomor Induk Berusaha)', style: BussnTypography.body14Medium),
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
        Text('Apakah rekening usaha terpisah?', style: BussnTypography.body14Medium),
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

  /// Langkah 4 (4/5): Setup Awal kas, modal, aset (PRD A-05) memakai MoneyField Task 1.
  Widget _buildStep4CashAndCapital() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
            border: Border.all(color: BussnColors.border),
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

  /// Langkah 5 (5/5): Utang & stok awal (PRD A-05).
  Widget _buildStep5DebtAndStock() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Utang usaha & stok awal', style: BussnTypography.h2_24),
        const SizedBox(height: BussnSpacing.xs),
        Text(
          'Terakhir, catat tanggungan usaha (jika ada) dan perkiraan stok bahanmu.',
          style: BussnTypography.body14.copyWith(color: BussnColors.textMuted),
        ),
        const SizedBox(height: BussnSpacing.lg),
        InkWell(
          borderRadius: BussnRadius.inputAll,
          onTap: () {
            BussnMotion.lightHaptic();
            setState(() => _noDebt = !_noDebt);
          },
          child: Container(
            constraints: const BoxConstraints(minHeight: BussnSpacing.touchMin),
            padding: const EdgeInsets.symmetric(
              horizontal: BussnSpacing.lg,
              vertical: BussnSpacing.md,
            ),
            decoration: BoxDecoration(
              color: _noDebt ? BussnColors.primarySoft : BussnColors.surfaceInput,
              borderRadius: BussnRadius.inputAll,
              border: Border.all(
                color: _noDebt ? BussnColors.primaryPressed : BussnColors.border,
                width: _noDebt ? 1.5 : 1,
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
                        style: BussnTypography.body14Medium,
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
        if (!_noDebt) ...[
          const SizedBox(height: BussnSpacing.md),
          Container(
            padding: const EdgeInsets.all(BussnSpacing.lg),
            decoration: BoxDecoration(
              color: BussnColors.surfaceCard,
              borderRadius: BussnRadius.cardAll,
              border: Border.all(color: BussnColors.border),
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
            border: Border.all(color: BussnColors.border),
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

/// Selektor kategori khas 4 kartu sudut + 1 lingkaran tengah ("Lainnya")
/// sesuai gambar acuan 201602.png, otomatis adaptif di layar 320 dp / skala 130%.
class _CategoryClusterSelector extends StatelessWidget {
  const _CategoryClusterSelector({
    required this.selected,
    required this.onSelected,
  });

  final String selected;
  final ValueChanged<String> onSelected;

  static const _items = [
    ('Makanan & Minuman', Icons.storefront_rounded),
    ('Retail', Icons.shopping_bag_rounded),
    ('Jasa', Icons.work_rounded),
    ('Usaha Rumahan', Icons.home_work_rounded),
    ('Lainnya', Icons.monetization_on_rounded),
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
                  leadingIcon: item.$2,
                  selected: selected == item.$1,
                  highlightGold: true,
                  onTap: () => onSelected(item.$1),
                ),
                const SizedBox(height: BussnSpacing.sm),
              ],
            ],
          );
        }

        // Tata letak 4 kartu sudut membulat mengelilingi lingkaran tengah "Lainnya" (201602.png)
        return SizedBox(
          height: 256,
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
                            icon: _items[0].$2,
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
                            icon: _items[1].$2,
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
                            icon: _items[2].$2,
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
                            icon: _items[3].$2,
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
              // Lingkaran tengah "Lainnya" dengan bingkai putih/krem seperti 201602.png
              BussnPressable(
                onTap: () => onSelected(_items[4].$1),
                semanticLabel: 'Pilih jenis usaha ${_items[4].$1}',
                child: Container(
                  width: 102,
                  height: 102,
                  decoration: BoxDecoration(
                    color: BussnColors.primary,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected == _items[4].$1
                          ? BussnColors.textPrimary
                          : BussnColors.bg,
                      width: selected == _items[4].$1 ? 3.5 : 5,
                    ),
                    boxShadow: BussnShadows.button,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _items[4].$2,
                        size: 30,
                        color: BussnColors.textPrimary,
                      ),
                      const SizedBox(height: 4),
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
    required this.icon,
    required this.selected,
    required this.radioAlignment,
    required this.labelAlignment,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final Alignment radioAlignment;
  final Alignment labelAlignment;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isTop = radioAlignment.y < 0;
    final isLeft = radioAlignment.x < 0;

    return BussnPressable(
      onTap: onTap,
      semanticLabel: 'Pilih jenis usaha $label',
      child: AnimatedContainer(
        duration: BussnMotion.duration(context, BussnMotion.pressDuration),
        padding: const EdgeInsets.all(BussnSpacing.md),
        decoration: BoxDecoration(
          color: selected ? BussnColors.amberCard : BussnColors.primary,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: selected ? BussnColors.textPrimary : BussnColors.primaryPressed,
            width: selected ? 2.2 : 1.0,
          ),
          boxShadow: BussnShadows.button,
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
            // Ikon usaha di sisi berlawanan radio
            Align(
              alignment: Alignment(-radioAlignment.x * 0.75, isTop ? -0.75 : 0.75),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: BussnColors.bgWarm.withValues(alpha: 0.85),
                  borderRadius: BussnRadius.chipAll,
                ),
                child: Icon(icon, size: 22, color: BussnColors.textPrimary),
              ),
            ),
            // Label gelap kontras tinggi (#1F2430 pada #F5C242 = 9,37:1)
            Align(
              alignment: labelAlignment,
              child: Padding(
                padding: EdgeInsets.only(
                  right: isLeft ? 40 : 0,
                  left: !isLeft ? 40 : 0,
                ),
                child: Text(
                  label,
                  maxLines: 2,
                  textAlign: isLeft ? TextAlign.left : TextAlign.right,
                  style: BussnTypography.body14Medium.copyWith(
                    fontWeight: FontWeight.w800,
                    height: 1.18,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu opsi pilihan radio krem pasir #F3E8CD mengikuti Onboarding 2 (210759.png).
class _SandRadioCard extends StatelessWidget {
  const _SandRadioCard({
    required this.label,
    required this.selected,
    required this.onTap,
    this.leadingIcon,
    this.highlightGold = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? leadingIcon;
  final bool highlightGold;

  @override
  Widget build(BuildContext context) {
    final bgColor = selected
        ? (highlightGold ? BussnColors.primary : BussnColors.primarySoft)
        : BussnColors.surfaceInput;

    return BussnPressable(
      onTap: onTap,
      semanticLabel: label,
      child: AnimatedContainer(
        duration: BussnMotion.duration(context, BussnMotion.pressDuration),
        constraints: const BoxConstraints(minHeight: 54),
        padding: const EdgeInsets.symmetric(
          horizontal: BussnSpacing.lg,
          vertical: BussnSpacing.md,
        ),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BussnRadius.inputAll,
          border: Border.all(
            color: selected ? BussnColors.primaryPressed : BussnColors.border,
            width: selected ? 1.8 : 1.0,
          ),
          boxShadow: selected ? BussnShadows.tile : const [],
        ),
        child: Row(
          children: [
            if (leadingIcon != null) ...[
              Icon(leadingIcon, size: 22, color: BussnColors.textPrimary),
              const SizedBox(width: BussnSpacing.md),
            ],
            Expanded(
              child: Text(
                label,
                style: BussnTypography.body14Medium.copyWith(
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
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
    );
  }
}

/// Ilustrasi kios toko hangat untuk Langkah 1 (terinspirasi 201602.png).
class _ShopIllustrationPainter extends CustomPainter {
  const _ShopIllustrationPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = BussnColors.textPrimary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Alas kios
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(8, 86, 120, 14),
        const Radius.circular(7),
      ),
      Paint()..color = BussnColors.track,
    );

    // Dinding kios putih-krem
    final body = RRect.fromRectAndRadius(
      const Rect.fromLTWH(20, 38, 96, 52),
      const Radius.circular(8),
    );
    canvas.drawRRect(body, Paint()..color = BussnColors.surface);
    canvas.drawRRect(body, stroke);

    // Atap kanopi bergaris oranye-putih (khas toko di 201602.png)
    for (int i = 0; i < 5; i++) {
      final left = 14.0 + (i * 21.6);
      final stripe = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, 20, 21.6, 24),
        const Radius.circular(6),
      );
      canvas.drawRRect(
        stripe,
        Paint()
          ..color = i.isEven
              ? const Color(0xFFE86A33)
              : BussnColors.primarySoft,
      );
      canvas.drawRRect(stripe, stroke);
    }

    // Jendela etalase & pintu
    final windowRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(32, 54, 40, 24),
      const Radius.circular(4),
    );
    canvas.drawRRect(windowRect, Paint()..color = BussnColors.primarySoft);
    canvas.drawRRect(windowRect, stroke);

    final doorRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(82, 54, 22, 36),
      const Radius.circular(4),
    );
    canvas.drawRRect(doorRect, Paint()..color = BussnColors.primary);
    canvas.drawRRect(doorRect, stroke);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Ilustrasi kalender hangat untuk Langkah 2 (terinspirasi Onboarding 2 di 210759.png).
class _CalendarIllustrationPainter extends CustomPainter {
  const _CalendarIllustrationPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = BussnColors.textPrimary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final body = RRect.fromRectAndRadius(
      const Rect.fromLTWH(12, 18, 72, 66),
      const Radius.circular(14),
    );
    canvas.drawRRect(body, Paint()..color = const Color(0xFFC94A3E));
    canvas.drawRRect(body, stroke);

    // Pengait kalender
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(26, 8, 8, 16),
        const Radius.circular(4),
      ),
      Paint()..color = BussnColors.surfaceCard,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(62, 8, 8, 16),
        const Radius.circular(4),
      ),
      Paint()..color = BussnColors.surfaceCard,
    );

    // Kotak tanggal putih 3x3
    final cellPaint = Paint()..color = BussnColors.surface;
    for (int row = 0; row < 3; row++) {
      for (int col = 0; col < 3; col++) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(24.0 + col * 18, 34.0 + row * 14, 12, 9),
            const Radius.circular(2.5),
          ),
          row == 1 && col == 1 ? (Paint()..color = BussnColors.primary) : cellPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

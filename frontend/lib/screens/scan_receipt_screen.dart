import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../data/dummy.dart';
import '../state/app_providers.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';
import '../widgets/bussn_button.dart';
import '../widgets/bussn_chip.dart';

/// Kamera tiruan berbingkai dengan animasi garis pindai (tanpa kamera asli).
/// Memanggil ReceiptRepository.scanReceipt (OCR tiruan) lalu menuju /catat/konfirmasi.
class ScanReceiptScreen extends ConsumerStatefulWidget {
  const ScanReceiptScreen({super.key});

  @override
  ConsumerState<ScanReceiptScreen> createState() => _ScanReceiptScreenState();
}

class _ScanReceiptScreenState extends ConsumerState<ScanReceiptScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _scanLineController;
  bool _isCapturing = false;
  bool _flashOn = false;
  bool _simulateBlurry = false;

  @override
  void initState() {
    super.initState();
    _scanLineController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (BussnMotion.isReduced(context)) {
      _scanLineController.stop();
      _scanLineController.value = 0.5;
    } else if (!_scanLineController.isAnimating) {
      _scanLineController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _scanLineController.dispose();
    super.dispose();
  }

  Future<void> _captureReceipt() async {
    if (_isCapturing) return;
    BussnMotion.lightHaptic();
    setState(() => _isCapturing = true);

    final ocrResult = await ref
        .read(bussnAppProvider.notifier)
        .scanReceipt(blurry: _simulateBlurry);

    if (!mounted) return;
    setState(() => _isCapturing = false);
    context.push('/catat/konfirmasi', extra: ocrResult);
  }

  @override
  Widget build(BuildContext context) {
    final reduced = BussnMotion.isReduced(context);

    return Scaffold(
      backgroundColor: BussnColors.darkAction,
      body: SafeArea(
        child: Column(
          children: [
            // Bar atas kamera tiruan
            Padding(
              padding: const EdgeInsets.fromLTRB(
                BussnSpacing.sm,
                BussnSpacing.sm,
                BussnSpacing.page,
                BussnSpacing.sm,
              ),
              child: Row(
                children: [
                  BussnPressable(
                    onTap: () => context.canPop()
                        ? context.pop()
                        : context.go('/beranda'),
                    semanticLabel: 'Tutup kamera struk',
                    child: const SizedBox(
                      width: BussnSpacing.touchMin,
                      height: BussnSpacing.touchMin,
                      child: Icon(
                        Icons.arrow_back_rounded,
                        color: BussnColors.textOnDark,
                      ),
                    ),
                  ),
                  const SizedBox(width: BussnSpacing.xs),
                  Expanded(
                    child: Text(
                      'Foto Struk Belanja',
                      style: BussnTypography.title16.copyWith(
                        color: BussnColors.textOnDark,
                      ),
                    ),
                  ),
                  BussnPressable(
                    onTap: () => setState(() => _flashOn = !_flashOn),
                    semanticLabel:
                        _flashOn ? 'Matikan lampu kilat' : 'Nyalakan lampu kilat',
                    child: Container(
                      width: BussnSpacing.touchMin,
                      height: BussnSpacing.touchMin,
                      decoration: BoxDecoration(
                        color: _flashOn
                            ? BussnColors.primary
                            : BussnColors.textOnDark.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        _flashOn
                            ? Icons.flash_on_rounded
                            : Icons.flash_off_rounded,
                        size: 22,
                        color: _flashOn
                            ? BussnColors.textPrimary
                            : BussnColors.textOnDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Toggle simulasi pra-cek buram (PRD 6.7)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: BussnSpacing.page),
              child: SizedBox(
                width: double.infinity,
                child: Wrap(
                  spacing: BussnSpacing.sm,
                  runSpacing: BussnSpacing.xs,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Arahkan struk ke dalam bingkai',
                      style: BussnTypography.caption12.copyWith(
                        color: BussnColors.primarySoft,
                      ),
                    ),
                    BussnChip(
                      label: _simulateBlurry ? 'Mode: Buram' : 'Cek mode buram',
                      icon: Icons.blur_on_rounded,
                      selected: _simulateBlurry,
                      onTap: () =>
                          setState(() => _simulateBlurry = !_simulateBlurry),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: BussnSpacing.md),

            // Viewfinder kamera tiruan dengan bingkai sudut emas & garis pindai animasi
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: BussnSpacing.page,
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        // Latar viewfinder hangat gelap
                        Container(
                          width: double.infinity,
                          height: double.infinity,
                          decoration: BoxDecoration(
                            color: const Color(0xFF151923),
                            borderRadius: BussnRadius.cardAll,
                            border: Border.all(
                              color: BussnColors.textOnDark
                                  .withValues(alpha: 0.12),
                            ),
                          ),
                        ),

                        // Kertas struk tiruan di dalam bingkai kamera
                        Padding(
                          padding: const EdgeInsets.all(BussnSpacing.xl),
                          child: _MockReceiptPaperPreview(
                            blurry: _simulateBlurry,
                          ),
                        ),

                        // Bingkai sudut emas + garis pindai bergerak naik-turun
                        Positioned.fill(
                          child: Padding(
                            padding: const EdgeInsets.all(BussnSpacing.lg),
                            child: AnimatedBuilder(
                              animation: _scanLineController,
                              builder: (context, _) {
                                return CustomPaint(
                                  painter: _ScanFramePainter(
                                    scanFraction: reduced
                                        ? 0.45
                                        : _scanLineController.value,
                                    isCapturing: _isCapturing,
                                  ),
                                );
                              },
                            ),
                          ),
                        ),

                        // Overlay status saat memindai
                        if (_isCapturing)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: BussnSpacing.lg,
                              vertical: BussnSpacing.md,
                            ),
                            decoration: BoxDecoration(
                              color: BussnColors.darkAction
                                  .withValues(alpha: 0.92),
                              borderRadius: BussnRadius.pillAll,
                              border: Border.all(
                                color: BussnColors.primary,
                                width: 1.4,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      BussnColors.primary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: BussnSpacing.sm),
                                Flexible(
                                  child: Text(
                                    'Membaca isi struk...',
                                    style: BussnTypography.body14Medium
                                        .copyWith(color: BussnColors.textOnDark),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),

            // Peringatan pra-cek struk buram (PRD 6.7: tetap boleh lanjut)
            if (_simulateBlurry)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  BussnSpacing.page,
                  BussnSpacing.md,
                  BussnSpacing.page,
                  0,
                ),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: BussnSpacing.md,
                    vertical: BussnSpacing.sm + 2,
                  ),
                  decoration: BoxDecoration(
                    color: BussnColors.yellowFieldBg,
                    borderRadius: BussnRadius.inputAll,
                    border: Border.all(color: BussnColors.yellowFieldBorder),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        size: 20,
                        color: BussnColors.yellowFieldText,
                      ),
                      const SizedBox(width: BussnSpacing.sm),
                      Expanded(
                        child: Text(
                          'Foto terlihat agak buram. Kamu bisa foto ulang atau tetap lanjutkan.',
                          style: BussnTypography.caption12.copyWith(
                            color: BussnColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Panel kontrol bawah kamera (Galeri • Rana • Isi Manual)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: BussnSpacing.md),
              padding: const EdgeInsets.fromLTRB(
                BussnSpacing.page,
                BussnSpacing.lg,
                BussnSpacing.page,
                BussnSpacing.lg,
              ),
              decoration: BoxDecoration(
                color: BussnColors.bgWarm,
                borderRadius: BussnRadius.sheetTop,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _CameraSideAction(
                          icon: Icons.photo_library_outlined,
                          label: 'Galeri',
                          onTap: _captureReceipt,
                        ),
                      ),
                      const SizedBox(width: BussnSpacing.sm),
                      // Tombol rana utama
                      BussnPressable(
                        onTap: _isCapturing ? null : _captureReceipt,
                        enabled: !_isCapturing,
                        semanticLabel: 'Potret struk sekarang',
                        child: Container(
                          width: 70,
                          height: 70,
                          decoration: BoxDecoration(
                            color: BussnColors.primary,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: BussnColors.textPrimary,
                              width: 4,
                            ),
                            boxShadow: BussnShadows.button,
                          ),
                          child: const Icon(
                            Icons.camera_alt_rounded,
                            size: 30,
                            color: BussnColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: BussnSpacing.sm),
                      Expanded(
                        child: _CameraSideAction(
                          icon: Icons.edit_note_rounded,
                          label: 'Isi manual',
                          onTap: () => context.push('/catat/pengeluaran'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: BussnSpacing.md),
                  BussnButton(
                    label: _isCapturing
                        ? 'Memindai struk...'
                        : 'Ambil Foto & Pindai Struk',
                    isLoading: _isCapturing,
                    leadingIcon: Icons.document_scanner_rounded,
                    onPressed: _isCapturing ? null : _captureReceipt,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CameraSideAction extends StatelessWidget {
  const _CameraSideAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return BussnPressable(
      onTap: onTap,
      semanticLabel: label,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: 72,
          minHeight: BussnSpacing.touchMin,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: BussnColors.surfaceInput,
                borderRadius: BussnRadius.inputAll,
                border: Border.all(color: BussnColors.border),
              ),
              child: Icon(icon, size: 22, color: BussnColors.textPrimary),
            ),
            const SizedBox(height: BussnSpacing.xs),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: BussnTypography.caption12.copyWith(
                  color: BussnColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pratinjau kertas struk tiruan di dalam jendela kamera.
class _MockReceiptPaperPreview extends StatelessWidget {
  const _MockReceiptPaperPreview({required this.blurry});

  final bool blurry;

  @override
  Widget build(BuildContext context) {
    final sample = BussnDummy.receiptSample;

    return AnimatedOpacity(
      duration: BussnMotion.duration(context, const Duration(milliseconds: 200)),
      opacity: blurry ? 0.55 : 0.96,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 260),
        padding: const EdgeInsets.all(BussnSpacing.lg),
        decoration: BoxDecoration(
          color: BussnColors.bg,
          borderRadius: BussnRadius.inputAll,
          border: Border.all(color: BussnColors.border),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: 340,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sample.storeName,
                  style: BussnTypography.body14Medium,
                ),
                Text(sample.dateTimeText, style: BussnTypography.caption12),
                const SizedBox(height: BussnSpacing.sm),
                const Divider(),
                const SizedBox(height: BussnSpacing.xs),
                for (final line in sample.items) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${line.qty} ${line.name}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: BussnTypography.caption12.copyWith(
                              color: BussnColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: BussnSpacing.sm),
                        Text(
                          line.priceText,
                          style: BussnTypography.tabular(
                            BussnTypography.caption12.copyWith(
                              color: BussnColors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: BussnSpacing.xs),
                const Divider(),
                const SizedBox(height: BussnSpacing.xs),
                Row(
                  children: [
                    Expanded(
                      child: Text('TOTAL', style: BussnTypography.body14Medium),
                    ),
                    const SizedBox(width: BussnSpacing.sm),
                    Text(
                      sample.totalText,
                      style: BussnTypography.tabular(BussnTypography.title16),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Melukis 4 sudut bingkai kamera emas + animasi garis pindai bercahaya.
class _ScanFramePainter extends CustomPainter {
  const _ScanFramePainter({
    required this.scanFraction,
    required this.isCapturing,
  });

  final double scanFraction;
  final bool isCapturing;

  @override
  void paint(Canvas canvas, Size size) {
    final cornerPaint = Paint()
      ..color = isCapturing ? BussnColors.brandLeafGreen : BussnColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    const len = 28.0;
    const r = 10.0;

    // Kiri atas
    canvas.drawPath(
      Path()
        ..moveTo(0, len)
        ..lineTo(0, r)
        ..quadraticBezierTo(0, 0, r, 0)
        ..lineTo(len, 0),
      cornerPaint,
    );
    // Kanan atas
    canvas.drawPath(
      Path()
        ..moveTo(size.width - len, 0)
        ..lineTo(size.width - r, 0)
        ..quadraticBezierTo(size.width, 0, size.width, r)
        ..lineTo(size.width, len),
      cornerPaint,
    );
    // Kiri bawah
    canvas.drawPath(
      Path()
        ..moveTo(0, size.height - len)
        ..lineTo(0, size.height - r)
        ..quadraticBezierTo(0, size.height, r, size.height)
        ..lineTo(len, size.height),
      cornerPaint,
    );
    // Kanan bawah
    canvas.drawPath(
      Path()
        ..moveTo(size.width - len, size.height)
        ..lineTo(size.width - r, size.height)
        ..quadraticBezierTo(
          size.width,
          size.height,
          size.width,
          size.height - r,
        )
        ..lineTo(size.width, size.height - len),
      cornerPaint,
    );

    // Garis pindai emas + pendaran lembut
    final y = 14 + (size.height - 28) * scanFraction.clamp(0.0, 1.0);
    final glowRect = Rect.fromLTWH(8, y - 16, size.width - 16, 32);
    final glowPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          BussnColors.primary.withValues(alpha: 0.0),
          BussnColors.primary.withValues(alpha: 0.35),
          BussnColors.primary.withValues(alpha: 0.0),
        ],
      ).createShader(glowRect);
    canvas.drawRect(glowRect, glowPaint);

    final linePaint = Paint()
      ..color = isCapturing ? BussnColors.brandLeafGreen : BussnColors.primary
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(10, y), Offset(size.width - 10, y), linePaint);
  }

  @override
  bool shouldRepaint(covariant _ScanFramePainter oldDelegate) {
    return oldDelegate.scanFraction != scanFraction ||
        oldDelegate.isCapturing != isCapturing;
  }
}

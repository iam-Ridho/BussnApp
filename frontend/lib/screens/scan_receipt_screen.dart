import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../data/dummy.dart';
import '../state/app_providers.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';
import '../widgets/bussn_button.dart';
import '../widgets/bussn_chip.dart';

/// Kamera tiruan berbingkai sudut emas + mock struk besar (~70% lebar, miring -2°)
/// dengan Hero('receipt-preview') ke Konfirmasi Struk. Tanpa tombol shutter bulat ganda.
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
                    semanticLabel: _flashOn
                        ? 'Matikan lampu kilat'
                        : 'Nyalakan lampu kilat',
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

            // Instruksi singkat + toggle simulasi buram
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
                      'Arahkan struk ke dalam bingkai emas',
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

            // Viewfinder kamera tinta gelap dengan mock struk ~70% lebar miring -2°
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: BussnSpacing.page,
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final paperWidth =
                        (constraints.maxWidth * 0.74).clamp(180.0, 290.0);
                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: double.infinity,
                          height: double.infinity,
                          decoration: BoxDecoration(
                            color: const Color(0xFF141822),
                            borderRadius: BussnRadius.cardAll,
                            border: Border.all(
                              color: BussnColors.textOnDark
                                  .withValues(alpha: 0.14),
                            ),
                          ),
                        ),

                        // Kertas struk tiruan miring -2° dengan Hero ke layar konfirmasi
                        Padding(
                          padding: const EdgeInsets.all(BussnSpacing.lg),
                          child: Transform.rotate(
                            angle: -0.035,
                            child: Hero(
                              tag: 'receipt-preview',
                              child: Material(
                                type: MaterialType.transparency,
                                child: SizedBox(
                                  width: paperWidth,
                                  child: _MockReceiptPaperPreview(
                                    blurry: _simulateBlurry,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),

                        // Bingkai sudut bracket emas + garis pindai emas berpendar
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

                        if (_isCapturing)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: BussnSpacing.lg,
                              vertical: BussnSpacing.md,
                            ),
                            decoration: BoxDecoration(
                              color: BussnColors.darkAction
                                  .withValues(alpha: 0.94),
                              borderRadius: BussnRadius.pillAll,
                              border: Border.all(
                                color: BussnColors.primary,
                                width: 1.5,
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

            // Panel bawah rapi tanpa shutter bulat ganda: satu CTA keycap utama + 2 aksi sekunder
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
                  BussnButton(
                    label: _isCapturing
                        ? 'Memindai struk...'
                        : 'Ambil Foto & Pindai Struk',
                    isLoading: _isCapturing,
                    leadingIcon: Icons.document_scanner_rounded,
                    onPressed: _isCapturing ? null : _captureReceipt,
                  ),
                  const SizedBox(height: BussnSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: BussnButton(
                          label: 'Pilih Galeri',
                          variant: BussnButtonVariant.secondaryCream,
                          leadingIcon: Icons.photo_library_outlined,
                          onPressed: _isCapturing ? null : _captureReceipt,
                        ),
                      ),
                      const SizedBox(width: BussnSpacing.sm),
                      Expanded(
                        child: BussnButton(
                          label: 'Isi manual',
                          variant: BussnButtonVariant.secondaryCream,
                          leadingIcon: Icons.edit_note_rounded,
                          onPressed: () => context.push('/catat/pengeluaran'),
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
    );
  }
}

/// Pratinjau kertas struk thermal tiruan di dalam jendela kamera.
class _MockReceiptPaperPreview extends StatelessWidget {
  const _MockReceiptPaperPreview({required this.blurry});

  final bool blurry;

  @override
  Widget build(BuildContext context) {
    final sample = BussnDummy.receiptSample;

    return AnimatedOpacity(
      duration: BussnMotion.duration(context, const Duration(milliseconds: 200)),
      opacity: blurry ? 0.55 : 0.98,
      child: Container(
        padding: const EdgeInsets.all(BussnSpacing.lg),
        decoration: BoxDecoration(
          color: BussnColors.bg,
          borderRadius: BussnRadius.tileAll,
          border: Border.all(color: BussnColors.border),
          boxShadow: const [
            BoxShadow(
              color: Color(0x4D000000),
              blurRadius: 20,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: 300,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        sample.storeName,
                        style: BussnTypography.title16,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: BussnColors.primarySoft,
                        borderRadius: BussnRadius.pillAll,
                      ),
                      child: Text(
                        'STRUK',
                        style: BussnTypography.caption12.copyWith(
                          color: BussnColors.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ],
                ),
                Text(sample.dateTimeText, style: BussnTypography.caption12),
                const SizedBox(height: BussnSpacing.sm),
                Container(height: 1, color: BussnColors.hairline),
                const SizedBox(height: BussnSpacing.sm),
                for (final line in sample.items) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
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
                const SizedBox(height: BussnSpacing.sm),
                Container(height: 1, color: BussnColors.hairline),
                const SizedBox(height: BussnSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: Text('TOTAL', style: BussnTypography.body14Medium),
                    ),
                    const SizedBox(width: BussnSpacing.sm),
                    Text(
                      sample.totalText,
                      style: BussnTypography.tabular(BussnTypography.h3_20),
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

/// Melukis 4 sudut bracket kamera emas + animasi garis pindai emas berpendar.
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
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    const len = 30.0;
    const r = 12.0;

    canvas.drawPath(
      Path()
        ..moveTo(0, len)
        ..lineTo(0, r)
        ..quadraticBezierTo(0, 0, r, 0)
        ..lineTo(len, 0),
      cornerPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(size.width - len, 0)
        ..lineTo(size.width - r, 0)
        ..quadraticBezierTo(size.width, 0, size.width, r)
        ..lineTo(size.width, len),
      cornerPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, size.height - len)
        ..lineTo(0, size.height - r)
        ..quadraticBezierTo(0, size.height, r, size.height)
        ..lineTo(len, size.height),
      cornerPaint,
    );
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

    final y = 14 + (size.height - 28) * scanFraction.clamp(0.0, 1.0);
    final glowRect = Rect.fromLTWH(8, y - 20, size.width - 16, 40);
    final glowPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          BussnColors.primary.withValues(alpha: 0.0),
          BussnColors.primary.withValues(alpha: 0.45),
          BussnColors.primary.withValues(alpha: 0.0),
        ],
      ).createShader(glowRect);
    canvas.drawRect(glowRect, glowPaint);

    final linePaint = Paint()
      ..color = isCapturing
          ? BussnColors.brandLeafGreen
          : BussnColors.primaryHighlight
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(10, y), Offset(size.width - 10, y), linePaint);
  }

  @override
  bool shouldRepaint(covariant _ScanFramePainter oldDelegate) {
    return oldDelegate.scanFraction != scanFraction ||
        oldDelegate.isCapturing != isCapturing;
  }
}

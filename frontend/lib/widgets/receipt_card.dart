import 'package:material_ui/material_ui.dart';
import '../data/dummy.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';

/// Kartu bertepi sobekan struk (khusus struk dan ringkasan transaksi).
/// Warna kertas krem hangat #FFFDF7 dengan border #E4D8BE diturunkan dari palet gambar acuan.
class ReceiptCard extends StatelessWidget {
  const ReceiptCard({
    super.key,
    required this.receipt,
    this.footerNote,
  });

  final ReceiptSample receipt;
  final String? footerNote;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const _ReceiptEdgeBorderPainter(),
      child: ClipPath(
        clipper: const _ReceiptTornClipper(),
        child: Container(
          width: double.infinity,
          color: BussnColors.surface,
          padding: const EdgeInsets.fromLTRB(
            BussnSpacing.page,
            BussnSpacing.xl,
            BussnSpacing.page,
            BussnSpacing.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header toko & kode struk
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: BussnColors.primarySoft,
                      borderRadius: BussnRadius.chipAll,
                    ),
                    child: const Icon(
                      Icons.receipt_long_rounded,
                      size: 22,
                      color: BussnColors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: BussnSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          receipt.storeName,
                          style: BussnTypography.title16,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          receipt.dateTimeText,
                          style: BussnTypography.caption12,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: BussnSpacing.md),
              Wrap(
                spacing: BussnSpacing.sm,
                runSpacing: BussnSpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: BussnSpacing.sm,
                      vertical: BussnSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: BussnColors.surfaceInput,
                      borderRadius: BussnRadius.pillAll,
                    ),
                    child: Text(
                      receipt.receiptCode,
                      style: BussnTypography.tabular(
                        BussnTypography.caption12.copyWith(
                          color: BussnColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: BussnSpacing.sm,
                      vertical: BussnSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: BussnColors.scoreGreenBg,
                      borderRadius: BussnRadius.pillAll,
                    ),
                    child: Text(
                      receipt.categoryTag,
                      style: BussnTypography.caption12.copyWith(
                        color: BussnColors.scoreGreenText,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: BussnSpacing.lg),
              const _DashedDivider(),
              const SizedBox(height: BussnSpacing.md),

              // Daftar barang (nilai statis dari dummy)
              for (final item in receipt.items) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: BussnSpacing.xs),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 34,
                        child: Text(
                          item.qty,
                          style: BussnTypography.tabular(
                            BussnTypography.body14Medium.copyWith(
                              color: BussnColors.textMuted,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          item.name,
                          style: BussnTypography.body14,
                        ),
                      ),
                      const SizedBox(width: BussnSpacing.sm),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 112),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Text(
                            item.priceText,
                            style: BussnTypography.tabular(
                              BussnTypography.body14Medium,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: BussnSpacing.md),
              const _DashedDivider(),
              const SizedBox(height: BussnSpacing.md),

              // Total (statis)
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  spacing: BussnSpacing.sm,
                  runSpacing: BussnSpacing.xs,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Total belanja',
                          style: BussnTypography.body14Medium,
                        ),
                        Text(
                          receipt.paymentMethod,
                          style: BussnTypography.caption12,
                        ),
                      ],
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        receipt.totalText,
                        style: BussnTypography.tabular(
                          BussnTypography.h3_20.copyWith(
                            color: BussnColors.textPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (footerNote != null) ...[
                const SizedBox(height: BussnSpacing.md),
                Text(
                  footerNote!,
                  style: BussnTypography.caption12,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Animasi berhasil simpan (600 ms): centang tergambar + struk meluncur masuk.
class SaveSuccessReceiptBanner extends StatefulWidget {
  const SaveSuccessReceiptBanner({
    super.key,
    required this.receipt,
    this.replayKey = 0,
  });

  final ReceiptSample receipt;
  final int replayKey;

  @override
  State<SaveSuccessReceiptBanner> createState() =>
      _SaveSuccessReceiptBannerState();
}

class _SaveSuccessReceiptBannerState extends State<SaveSuccessReceiptBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: BussnMotion.saveSuccessDuration,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _play();
  }

  @override
  void didUpdateWidget(covariant SaveSuccessReceiptBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.replayKey != widget.replayKey) {
      _play();
    }
  }

  void _play() {
    if (BussnMotion.isReduced(context)) {
      _controller.value = 1.0;
    } else {
      _controller
        ..reset()
        ..forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = BussnMotion.isReduced(context);
    final checkProgress = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.55, curve: Curves.easeOutCubic),
    );
    final slideProgress = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.25, 1.0, curve: Curves.easeOutCubic),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: BussnSpacing.lg,
            vertical: BussnSpacing.md,
          ),
          decoration: BoxDecoration(
            color: BussnColors.scoreGreenBg,
            borderRadius: BussnRadius.inputAll,
            border: Border.all(color: BussnColors.scoreGreen, width: 1.2),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 28,
                height: 28,
                child: AnimatedBuilder(
                  animation: checkProgress,
                  builder: (context, _) {
                    return CustomPaint(
                      painter: _DrawnCheckPainter(
                        progress: reduced ? 1.0 : checkProgress.value,
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: BussnSpacing.md),
              Expanded(
                child: Text(
                  'Struk tersimpan rapi ke catatan usahamu',
                  style: BussnTypography.body14Medium.copyWith(
                    color: BussnColors.scoreGreenText,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: BussnSpacing.md),
        AnimatedBuilder(
          animation: slideProgress,
          builder: (context, child) {
            final t = reduced ? 1.0 : slideProgress.value;
            return Opacity(
              opacity: t,
              child: Transform.translate(
                offset: Offset(0, (1 - t) * 18),
                child: child,
              ),
            );
          },
          child: ReceiptCard(
            receipt: widget.receipt,
            footerNote: 'Tersimpan sebagai bukti pengeluaran usaha.',
          ),
        ),
      ],
    );
  }
}

class _DrawnCheckPainter extends CustomPainter {
  const _DrawnCheckPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    canvas.drawCircle(
      center,
      radius,
      Paint()..color = BussnColors.scoreGreen,
    );

    if (progress <= 0) return;

    final p1 = Offset(size.width * 0.27, size.height * 0.52);
    final p2 = Offset(size.width * 0.44, size.height * 0.68);
    final p3 = Offset(size.width * 0.74, size.height * 0.34);

    final path = Path()..moveTo(p1.dx, p1.dy);
    if (progress < 0.45) {
      final t = progress / 0.45;
      path.lineTo(
        p1.dx + (p2.dx - p1.dx) * t,
        p1.dy + (p2.dy - p1.dy) * t,
      );
    } else {
      final t = (progress - 0.45) / 0.55;
      path
        ..lineTo(p2.dx, p2.dy)
        ..lineTo(
          p2.dx + (p3.dx - p2.dx) * t,
          p2.dy + (p3.dy - p2.dy) * t,
        );
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = BussnColors.textOnDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _DrawnCheckPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _DashedDivider extends StatelessWidget {
  const _DashedDivider();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 1,
      width: double.infinity,
      child: CustomPaint(painter: _DashedLinePainter()),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = BussnColors.borderStrong
      ..strokeWidth = 1;
    const dashWidth = 5.0;
    const dashSpace = 4.0;
    double x = 0;
    while (x < size.width) {
      canvas.drawLine(Offset(x, 0), Offset(x + dashWidth, 0), paint);
      x += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

Path _buildTornReceiptPath(Size size) {
  const toothWidth = 12.0;
  const toothHeight = 6.0;
  final path = Path()..moveTo(0, toothHeight);

  // Tepi sobekan atas
  double x = 0;
  while (x < size.width) {
    final nextX = (x + toothWidth).clamp(0.0, size.width);
    final midX = (x + nextX) / 2;
    path.lineTo(midX, 0);
    path.lineTo(nextX, toothHeight);
    x = nextX;
  }

  path.lineTo(size.width, size.height - toothHeight);

  // Tepi sobekan bawah
  x = size.width;
  while (x > 0) {
    final nextX = (x - toothWidth).clamp(0.0, size.width);
    final midX = (x + nextX) / 2;
    path.lineTo(midX, size.height);
    path.lineTo(nextX, size.height - toothHeight);
    x = nextX;
  }

  path.close();
  return path;
}

class _ReceiptTornClipper extends CustomClipper<Path> {
  const _ReceiptTornClipper();

  @override
  Path getClip(Size size) => _buildTornReceiptPath(size);

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _ReceiptEdgeBorderPainter extends CustomPainter {
  const _ReceiptEdgeBorderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final path = _buildTornReceiptPath(size);
    canvas.drawShadow(path, const Color(0x261F2430), 6, false);
    canvas.drawPath(
      path,
      Paint()
        ..color = BussnColors.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

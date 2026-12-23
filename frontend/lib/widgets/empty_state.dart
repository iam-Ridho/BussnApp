import 'package:material_ui/material_ui.dart';
import '../theme/tokens.dart';
import 'bussn_button.dart';

/// Komponen EmptyState (hari pertama / data kosong) dengan ilustrasi vektor CustomPainter
/// bergaya garis #1F2430 + emas pastel #FFE093/#F5C242 seperti ilustrasi aspek di 201637.png.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(BussnSpacing.xl),
      decoration: BoxDecoration(
        color: BussnColors.surfaceCard,
        borderRadius: BussnRadius.cardAll,
        border: Border.all(color: BussnColors.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 112,
            height: 84,
            decoration: BoxDecoration(
              color: BussnColors.primarySoft,
              borderRadius: BussnRadius.tileAll,
              boxShadow: BussnShadows.tile,
            ),
            child: const Center(
              child: CustomPaint(
                size: Size(76, 60),
                painter: _EmptyNotebookPainter(),
              ),
            ),
          ),
          const SizedBox(height: BussnSpacing.lg),
          Text(
            title,
            textAlign: TextAlign.center,
            style: BussnTypography.title16,
          ),
          const SizedBox(height: BussnSpacing.sm),
          Text(
            message,
            textAlign: TextAlign.center,
            style: BussnTypography.body14.copyWith(
              color: BussnColors.textMuted,
            ),
          ),
          const SizedBox(height: BussnSpacing.lg),
          BussnButton(
            label: actionLabel,
            onPressed: onAction,
            trailingIcon: Icons.arrow_forward_rounded,
          ),
        ],
      ),
    );
  }
}

/// Ilustrasi papan catatan & pena bergaya vektor garis gelap + aksen emas (201637.png).
class _EmptyNotebookPainter extends CustomPainter {
  const _EmptyNotebookPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = BussnColors.textPrimary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final whiteFill = Paint()..color = BussnColors.surface;
    final goldFill = Paint()..color = BussnColors.primary;

    // Papan catatan putih
    final boardRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(16, 8, 38, 46),
      const Radius.circular(6),
    );
    canvas.drawRRect(boardRect, whiteFill);
    canvas.drawRRect(boardRect, stroke);

    // Klip atas
    final clipRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(27, 4, 16, 8),
      const Radius.circular(3),
    );
    canvas.drawRRect(clipRect, Paint()..color = BussnColors.textPrimary);

    // Garis catatan di dalam papan
    canvas.drawLine(const Offset(24, 22), const Offset(44, 22), stroke);
    canvas.drawLine(const Offset(24, 30), const Offset(40, 30), stroke);
    canvas.drawLine(const Offset(24, 38), const Offset(36, 38), stroke);

    // Lencana centang emas di sudut kanan bawah
    canvas.drawCircle(const Offset(53, 44), 11, goldFill);
    canvas.drawCircle(const Offset(53, 44), 11, stroke);
    final check = Path()
      ..moveTo(48.5, 44.5)
      ..lineTo(51.8, 47.5)
      ..lineTo(57.8, 41.0);
    canvas.drawPath(check, stroke);

    // Garis kilau kecil (sparkle) khas ilustrasi 201637.png
    final sparkPaint = Paint()
      ..color = BussnColors.primaryPressed
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(6, 22), const Offset(11, 24), sparkPaint);
    canvas.drawLine(const Offset(5, 31), const Offset(10, 31), sparkPaint);
    canvas.drawLine(const Offset(62, 16), const Offset(67, 13), sparkPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

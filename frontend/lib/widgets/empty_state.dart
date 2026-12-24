import 'package:material_ui/material_ui.dart';
import '../theme/tokens.dart';
import 'bussn_button.dart';
import 'bussn_illustration.dart';

/// Komponen EmptyState (hari pertama / data kosong) memakai ilustrasi 3D clay
/// dengan contact shadow lembut di atas kartu krem berbayangan `soft`.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
    this.art = BussnArt.notepadPen,
  });

  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;
  final BussnArt art;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(BussnSpacing.xl),
      decoration: BoxDecoration(
        color: BussnColors.surfaceCard,
        borderRadius: BussnRadius.cardAll,
        boxShadow: BussnShadows.soft,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          BussnIllustration(
            art: art,
            size: 112,
            contactShadow: true,
          ),
          const SizedBox(height: BussnSpacing.lg),
          Text(
            title,
            textAlign: TextAlign.center,
            style: BussnTypography.h3_20,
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
